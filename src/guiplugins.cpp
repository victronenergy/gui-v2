/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include "guiplugins.h"
#include "logging.h"
#include "language.h"
#include "allservicesmodel.h"
#include "backendconnection.h"
#include "colorderivation.h"
#include "themeobjects.h"

#include <QResource>
#include <QTranslator>
#include <QCoreApplication>
#include <QDir>
#include <QFile>
#include <QFileSystemWatcher>
#include <QCryptographicHash>
#include <QRegularExpression>
#include <QVersionNumber>
#include <QFontDatabase>

#include <QJsonDocument>
#include <QJsonArray>
#include <QJsonObject>
#include <QJsonValue>

#include <QQmlComponent>
#include <QQmlInfo>
#include <QPointer>
#include <QtNumeric>

#include <algorithm>
#include <memory>

using namespace Victron::VenusOS;

namespace {
	// Whether checkPluginName() accepts the example and test app IDs. Qt defines QT_NO_DEBUG in
	// every build that is not a Debug build.
#ifdef QT_NO_DEBUG
	bool s_acceptExampleAndTestAppIds = false;
#else
	bool s_acceptExampleAndTestAppIds = true;
#endif

	// Checks the value of fieldName, a required version of moduleName from a compiled plugin,
	// against the module's version in this build, moduleMajor.moduleMinor.
	// Returns an empty string if the value is missing or this build has that version,
	// or the reason why not.
	QString checkRequiredModuleVersion(const QJsonValue &value, const QString &fieldName,
			const QString &moduleName, int moduleMajor, int moduleMinor) {
		if (value.isUndefined()) {
			return QString();
		}
		static const QRegularExpression versionExpression(QStringLiteral("^(\\d+)\\.(\\d+)$"));
		const QRegularExpressionMatch match = versionExpression.match(value.toString());
		if (!value.isString() || !match.hasMatch()) {
			return QStringLiteral("%1 is not a \"major.minor\" string").arg(fieldName);
		}
		bool majorOk = false;
		bool minorOk = false;
		const int major = match.captured(1).toInt(&majorOk);
		const int minor = match.captured(2).toInt(&minorOk);
		const QString supported = QStringLiteral("%1.%2").arg(moduleMajor).arg(moduleMinor);
		if (!majorOk || !minorOk || major != moduleMajor) {
			return QStringLiteral("it needs %1 %2, but this GUI has %3").arg(moduleName, value.toString(), supported);
		}
		if (minor > moduleMinor) {
			return QStringLiteral("it needs %1 %2, but this GUI only has %3").arg(moduleName, value.toString(), supported);
		}
		return QString();
	}

	// Returns a path that QFile and QFontDatabase accept, or an empty string.
	QString localFilePath(const QUrl &url) {
		if (url.scheme() == QLatin1String("qrc")) {
			return QLatin1Char(':') + url.path();
		}
		return url.isLocalFile() ? url.toLocalFile() : QString();
	}

	// The family name that this plugin's own font files registered, or empty.
	// The match is case-insensitive; the returned name is the one the file
	// registered, which is what Qt looks up later.
	QString familyRegisteredByPlugin(const QStringList &registeredFamilies, const QString &requested) {
		for (const QString &family : registeredFamilies) {
			if (family.compare(requested, Qt::CaseInsensitive) == 0) {
				return family;
			}
		}
		return QString();
	}

	// The compiler rejects a Branding file that imports anything else. This
	// warning covers a resource file that was built by hand, without the compiler.
	void warnAboutBrandingImports(const QUrl &url, const QString &pluginName) {
		static const QStringList allowedImports = {
			QStringLiteral("Victron.Branding"),
			QStringLiteral("QtQml"),
			QStringLiteral("QtQuick"),
		};
		static const QRegularExpression importExpression(QStringLiteral("^\\s*import\\s+([^\\s;]+)"));
		QFile file(localFilePath(url));
		if (!file.open(QIODevice::ReadOnly | QIODevice::Text)) {
			return;
		}
		while (!file.atEnd()) {
			const QString line = QString::fromUtf8(file.readLine());
			const QRegularExpressionMatch match = importExpression.match(line);
			if (match.hasMatch() && !allowedImports.contains(match.captured(1))) {
				qCWarning(venusGui).noquote() << "Branding file" << url.toString() << "in plugin" << pluginName
						<< "imports" << match.captured(1) << "- only Victron.Branding, QtQml and QtQuick are supported";
			}
		}
	}

	// location is optional. A missing key defaults to BeforeNotifications.
	// A present value must be an integer in the named range; it is not clamped.
	bool readNavigationPageLocation(const QJsonObject &integration,
			GuiPluginLoader::NavigationPageLocation *location, QString *reason)
	{
		const QString key = QStringLiteral("location");
		if (!integration.contains(key)) {
			*location = GuiPluginLoader::NavigationPageLocation_BeforeNotifications;
			return true;
		}

		const QJsonValue value = integration.value(key);
		if (!value.isDouble()) {
			*reason = QStringLiteral("location is not an integer");
			return false;
		}

		// Reject non-finite and out-of-range values before casting. Casting a
		// double that does not fit in int is undefined.
		const double number = value.toDouble();
		if (!qIsFinite(number)) {
			*reason = QStringLiteral("location is not an integer");
			return false;
		}
		// Cast before comparing. Comparing the enum with this double warns.
		const int firstLocation = static_cast<int>(GuiPluginLoader::NavigationPageLocation_BeforeBoat);
		const int lastLocation = static_cast<int>(GuiPluginLoader::NavigationPageLocation_AfterSettings);
		if (number < firstLocation || number > lastLocation) {
			*reason = QStringLiteral("location is out of range");
			return false;
		}
		const int asInt = static_cast<int>(number);
		if (static_cast<double>(asInt) != number) {
			*reason = QStringLiteral("location is not an integer");
			return false;
		}

		*location = static_cast<GuiPluginLoader::NavigationPageLocation>(asInt);
		return true;
	}

	// A caller that passes only the file name selects the first page with that name.
	bool navigationPageFileNameIsReserved(const QString &url, QString *reason)
	{
		const int slash = url.lastIndexOf(QLatin1Char('/'));
		const QString fileName = slash < 0 ? url : url.mid(slash + 1);
		static const QStringList reservedNames = {
			QStringLiteral("BoatPage.qml"),
			QStringLiteral("BriefPage.qml"),
			QStringLiteral("OverviewPage.qml"),
			QStringLiteral("LevelsPage.qml"),
			QStringLiteral("NotificationsPage.qml"),
			QStringLiteral("SettingsPage.qml"),
		};
		if (!reservedNames.contains(fileName)) {
			return false;
		}
		*reason = QStringLiteral("navigation page file name matches a built-in page");
		return true;
	}

	QString enabledAppsDir() {
#if defined(VENUS_GX_BUILD)
		// Custom Applications available on the GX are in:
		// /data/apps/available/[app-name]
		// and when enabled the folder will be symlinked into:
		// /data/apps/enabled/[app-name]
		// Each application may consist of a variety of different parts,
		// including Node-RED plugins, system services, and gui-v2 plugins.
		// The gui-v2 plugins will be found under a `gui-v2` subdirectory,
		// e.g.: /data/apps/enabled/[app-name]/gui-v2/
		const QString path = QStringLiteral("/data/apps/enabled/");
		QDir dir;
		if (!dir.exists(path)) {
			if (!dir.mkpath(path)) {
				qCWarning(venusGui) << "/data/apps/enabled/ does not exist and could not be created!";
				return QString();
			}
		}
		return path;
#else
		return QString();
#endif
	}

	QStringList guiPluginDirs(const QString &appsDirPath) {
#if defined(VENUS_GX_BUILD)
		// enumerate the enabled appsDirPath for application subdirectories.
		QDir appsDir = QDir::root();
		if (appsDir.cd(appsDirPath)) {
			const QStringList appDirs = appsDir.entryList(QDir::Dirs | QDir::NoDotAndDotDot);

			// for each application subdirectory, find those which include a `gui-v2` plugins subdirectory.
			// each such directory should be appended to the list of directories to watch.
			QStringList pluginDirs;
			for (const QString &appDirPath : appDirs) {
				QDir appDir = appsDir;
				if (!appDir.cd(appDirPath)) {
					qCWarning(venusGui) << "Cannot cd into application directory:" << appDir.filePath(appDirPath);
					continue;
				}
				qCInfo(venusGui) << "Checking application directory:" << appDir.absolutePath() << "for gui-v2 plugins directory...";
				if (!appDir.cd(QStringLiteral("gui-v2"))) {
					qCWarning(venusGui) << "Application" << appDir.absolutePath() << "does not contain a gui-v2 plugins directory.";
				} else {
					qCInfo(venusGui) << "Found gui-v2 plugin directory:" << appDir.absolutePath();
					pluginDirs.append(appDir.absolutePath());
				}
			}
			return pluginDirs;
		}
		return QStringList();
#elif defined(VENUS_DESKTOP_BUILD)
		const QByteArray overrideDir = qgetenv("VENUS_GUI_PLUGINS_DIR");
		if (!overrideDir.isEmpty()) {
			return QStringList { QString::fromLocal8Bit(overrideDir) };
		}
		// look in ~appdir/plugins/
		const QString appDirPath = QCoreApplication::applicationDirPath();
		QDir pluginDir = QDir(appDirPath);
		if (!pluginDir.exists(QStringLiteral("plugins"))
				&& !pluginDir.mkdir(QStringLiteral("plugins"))) {
			qCWarning(venusGui) << QStringLiteral("%1/%2").arg(appDirPath, QStringLiteral("plugins"))
				<< "does not exist and could not be created!";
			return QStringList();
		}
		if (pluginDir.cd(QStringLiteral("plugins"))) {
			return QStringList { pluginDir.canonicalPath() };
		}
		return QStringList();
#else
		return QStringList();
#endif
	}

	// The Victron.GuiPlugins module version of this build. cmake/ModuleGuiPlugins.cmake sets it.
	constexpr int GuiPluginsModuleMajorVersion = VICTRON_GUIPLUGINS_VERSION_MAJOR;
	constexpr int GuiPluginsModuleMinorVersion = VICTRON_GUIPLUGINS_VERSION_MINOR;
}

GuiPluginLoader* GuiPluginLoader::create(QQmlEngine *engine, QJSEngine *)
{
	static GuiPluginLoader* instance = new GuiPluginLoader(engine, nullptr);
	if (engine && !instance->m_qmlEngine) {
		instance->m_qmlEngine = engine;
		instance->loadPendingBrandingAndCards();
	}
	return instance;
}

GuiPluginLoader::GuiPluginLoader(QQmlEngine *engine, QObject *parent)
	: QObject(parent), m_appsTimeoutTimer(this), m_appsChangedTimer(this), m_invokeOnceTimer(this), m_timeoutTimer(this), m_qmlEngine(engine)
{
	Language *languageSingleton = Language::create();
	connect(languageSingleton, &Language::currentLanguageChanged,
		this, [this, languageSingleton] {
			for (const GuiPlugin &p : std::as_const(m_plugins)) {
				if (!p.translations().isEmpty()) {
					installPluginTranslatorForLanguage(p.name(), languageSingleton->getCurrentLanguage());
				}
			}
		});

	const bool loadFromMqtt =
#if defined(VENUS_WEBASSEMBLY_BUILD)
		true;  // always load from MQTT
#elif defined(VENUS_GX_BUILD)
		false; // always load from filesystem
#else
		// for desktop builds, load from filesystem unless --mqtt is specified
		BackendConnection::create()->type() == BackendConnection::MqttSource;
#endif
	qCInfo(venusGui).noquote() << "Gui plugins will be loaded from" << (loadFromMqtt ? "MQTT" : "filesystem");

	// Follow which apps venus-app-manager has enabled. Several values can change at once, such as
	// when an app is added, so the plugins are reloaded once they have all changed.
	m_appsChangedTimer.setSingleShot(true);
	m_appsChangedTimer.setInterval(100);
	connect(&m_appsChangedTimer, &QTimer::timeout, this, [this] {
		if (!m_appsKnown) {
			if (!appsPending()) {
				stopWaitingForApps();
			}
			return;
		}
		// Reloading the plugins reloads the UI, so only do it if an app that has plugins was
		// enabled or disabled. Until the plugins are first populated, there are none to reload.
		// While the backend is not ready, its values are not current.
		if (m_busy || BackendConnection::create()->state() != BackendConnection::Ready) {
			return;
		}
		QSet<QString> enabled = enabledAppIds();
		enabled.intersect(m_pluginAppIds);
		if (enabled != m_loadedAppIds) {
			populatePlugins();
		}
	});
	// If venus-app-manager does not publish its apps, load the plugins that do not need it.
	m_appsTimeoutTimer.setSingleShot(true);
	m_appsTimeoutTimer.setInterval(15000);
	connect(&m_appsTimeoutTimer, &QTimer::timeout, this, [this] {
		if (!m_appsKnown) {
			qCWarning(venusGui) << "Timed out waiting for venus-app-manager to publish its apps."
					<< "Loading the plugins of the apps that are known to be enabled.";
			stopWaitingForApps();
		}
	});
	AllServicesModel *allServicesModel = AllServicesModel::create();
	const auto findAppManagerService = [allServicesModel] {
		const QString uid = BackendConnection::create()->serviceUidForType(QStringLiteral("appmanager"));
		return allServicesModel->itemAt(allServicesModel->indexOf(uid));
	};
	connect(allServicesModel, &AllServicesModel::serviceAdded, this, [this](VeQItem *serviceItem) {
		if (serviceItem->uniqueId() == BackendConnection::create()->serviceUidForType(QStringLiteral("appmanager"))) {
			setAppManagerServiceItem(serviceItem);
		}
	});
	connect(allServicesModel, &AllServicesModel::serviceAboutToBeRemoved, this, [this](VeQItem *serviceItem) {
		if (serviceItem->uniqueId() == BackendConnection::create()->serviceUidForType(QStringLiteral("appmanager"))) {
			setAppManagerServiceItem(nullptr);
		}
	});
	connect(allServicesModel, &QAbstractItemModel::modelReset, this, [this, findAppManagerService] {
		setAppManagerServiceItem(findAppManagerService());
	});
	setAppManagerServiceItem(findAppManagerService());
	connect(BackendConnection::create(), &BackendConnection::stateChanged,
			this, &GuiPluginLoader::backendStateChanged);
	backendStateChanged();
	if (!appsPending()) {
		m_appsKnown = true;
	}

	// Initialise a single-shot timer for invoke-once behaviour related to plugin loading.
	// This ensures that even if multiple plugins are changed at the same time, we only
	// reload and re-initialise the plugins once.
	m_invokeOnceTimer.setSingleShot(true);
	m_invokeOnceTimer.setInterval(100); // file operations are asynchronous, so give some leeway.
	if (loadFromMqtt) {
		// Allow some time to receive plugin metadata from the broker.
		// If the broker does not publish GuiCustomizations topics
		// within that time, we assume that it is an older broker
		// which does not support gui plugins on MQTT.
		m_timeoutTimer.setSingleShot(true);
		m_timeoutTimer.setInterval(15000);
		connect(&m_timeoutTimer, &QTimer::timeout, this, &GuiPluginLoader::timeoutMqttPluginPaths);
		m_timeoutTimer.start();

		// Set up MQTT watchers on the gui plugins path,
		// and read plugin data from those MQTT paths (if they exist).
		connect(&m_invokeOnceTimer, &QTimer::timeout, this, &GuiPluginLoader::watchMqttPluginPaths);
		BackendConnection *backend = BackendConnection::create();
		connect(backend, &BackendConnection::stateChanged,
				this, &GuiPluginLoader::triggerWatchMqttPluginPaths,
				Qt::UniqueConnection);
		watchMqttPluginPaths();
		return;
	}

	// Set up a filesystem watcher on the enabled applications dir (if it exists).
	connect(&m_invokeOnceTimer, &QTimer::timeout, this, &GuiPluginLoader::initPlugins);
	const QString appsDir = enabledAppsDir();
	if (!appsDir.isEmpty()) {
		m_enabledAppsDirWatcher = new QFileSystemWatcher(QStringList { appsDir }, this);
		connect(m_enabledAppsDirWatcher, &QFileSystemWatcher::directoryChanged,
			this, &GuiPluginLoader::watchPluginDirs);
	}

	// Set up filesystem watchers on all of the plugin dirs (if they exist),
	// and read in plugin data from those plugin dirs.
	watchPluginDirs(appsDir);

	// Now force initialisation of plugins immediately rather than waiting
	// for the invoke-once timer to complete.
	m_invokeOnceTimer.stop();
	initPlugins();
}

GuiPluginLoader::~GuiPluginLoader()
{
}

bool GuiPluginLoader::busy() const
{
	return m_busy;
}

QString GuiPluginLoader::pluginsJson() const
{
	return m_pluginsJson;
}

void GuiPluginLoader::setPluginsJson(const QString &json)
{
	if (m_pluginsJson != json) {
		m_pluginsJson = json;
		Q_EMIT pluginsJsonChanged();
		populatePlugins();
	}
}

QVector<GuiPlugin> GuiPluginLoader::plugins() const
{
	return m_plugins;
}

GuiPlugin GuiPluginLoader::plugin(const QString &name) const
{
	for (const GuiPlugin &p : std::as_const(m_plugins)) {
		if (p.name() == name) {
			return p;
		}
	}

	return GuiPlugin();
}

void GuiPluginLoader::timeoutMqttPluginPaths()
{
	qCInfo(venusGui) << "timeout: backend not ready, cannot load gui plugins";
	m_invokeOnceTimer.stop();
	initPlugins();
}

void GuiPluginLoader::triggerWatchMqttPluginPaths()
{
	// coalesce signals in case multiple filesystem changes are recognised and published to MQTT in short succession.
	m_invokeOnceTimer.start();
}

void GuiPluginLoader::onEnabledCustomisationsSynchronized(VeQItem::State state)
{
	if (state == VeQItem::Synchronized) {
		triggerWatchMqttPluginPaths();
	}
}

void GuiPluginLoader::watchMqttPluginPaths()
{
	BackendConnection *backend = BackendConnection::create();
	if (backend->state() != BackendConnection::Ready) {
		abandonMqttFetches();
		return;
	}

	// If the backend is ready, it should have published the GuiCustomizations topic.
	m_timeoutTimer.stop();

	if (backend->type() != BackendConnection::MqttSource) {
		// only load gui plugins from MQTT, not DBus (on CerboGX we load directly from filesystem).
		// immediately initPlugins() to transition to busy=false.
		qCInfo(venusGui) << "backend not connected to MQTT.";
		abandonMqttFetches();
		initPlugins();
		return;
	}

	VeQItem *guiCustomizations = backend->producer() && backend->producer()->services()
			? backend->producer()->services()->itemChildren().value(QStringLiteral("GuiCustomizations"))
			: nullptr;
	if (!guiCustomizations) {
		qCInfo(venusGui) << "No gui plugins metadata available from MQTT.";
		abandonMqttFetches();
		initMqttPlugins({}); // no plugins to init, but transition to busy=false state.
		return;
	}

	VeQItem *enabledCustomisationsItem = guiCustomizations->itemChildren().value(QStringLiteral("Applist"));
	if (!enabledCustomisationsItem) {
		qCInfo(venusGui) << "No gui plugins list available from MQTT.";
		abandonMqttFetches();
		initMqttPlugins({}); // no plugins to init, but transition to busy=false state.
		return;
	}

	qCInfo(venusGui) << "Loading enabled plugins from MQTT.";
	connect(enabledCustomisationsItem, &VeQItem::valueChanged, this, &GuiPluginLoader::triggerWatchMqttPluginPaths, static_cast<Qt::ConnectionType>(Qt::UniqueConnection | Qt::QueuedConnection));
	connect(enabledCustomisationsItem, &VeQItem::stateChanged, this, &GuiPluginLoader::onEnabledCustomisationsSynchronized, static_cast<Qt::ConnectionType>(Qt::UniqueConnection | Qt::QueuedConnection));
	enabledCustomisationsItem->getValue(true);
	if (enabledCustomisationsItem->getState() != VeQItem::Synchronized) {
		abandonMqttFetches();
		return; // onEnabledCustomisationsSynchronized -> triggerWatchMqttPluginPaths will retry
	}

	disconnect(enabledCustomisationsItem, &VeQItem::stateChanged, this, &GuiPluginLoader::onEnabledCustomisationsSynchronized);
	const QMap<QString, QString> enabledCustomisations = enabledCustomisationsFrom(enabledCustomisationsItem);
	if (enabledCustomisations.isEmpty()) {
		qCInfo(venusGui) << "No enabled gui plugins available from MQTT.";
		abandonMqttFetches();
		initMqttPlugins({}); // no plugins to init, but transition to busy=false state.
		return;
	}

	VeQItem *apps = guiCustomizations->itemChildren().value(QStringLiteral("Apps"));
	if (!apps) {
		qCInfo(venusGui) << "No enabled gui plugin data available from MQTT.";
		abandonMqttFetches();
		initMqttPlugins({}); // no plugins to init, but transition to busy=false state.
		return;
	}

	// Fetch only the plugins that are new, or whose sha256 has changed. A plugin that was
	// disabled stays fetched, so that enabling it again with the same sha256 needs no fetch.
	abandonMqttFetches();
	for (auto it = m_mqttPlugins.begin(); it != m_mqttPlugins.end();) {
		const auto listed = enabledCustomisations.constFind(it.key());
		if (listed != enabledCustomisations.cend() && *listed != it->sha256) {
			it = m_mqttPlugins.erase(it);
		} else {
			++it;
		}
	}
	const QStringList enabled = enabledCustomisations.keys();
	for (const QString &name : enabled) {
		if (m_mqttPlugins.contains(name)) {
			continue;
		}
		VeQItem *currCustomisation = apps->itemChildren().value(name);
		VeQItem *currInfo = currCustomisation ? currCustomisation->itemChildren().value(QStringLiteral("info")) : nullptr;
		if (!currInfo) {
			continue; // we could retry after some time, but for now just ignore the broken plugin tree.
		}

		qCInfo(venusGui) << "Loading gui plugin:" << name << "from MQTT";
		GuiPluginMqttFetcher *currFetcher = new GuiPluginMqttFetcher(name, enabledCustomisations.value(name), currCustomisation, currInfo, this);
		m_mqttFetchers.append(currFetcher);
		connect(currFetcher, &GuiPluginMqttFetcher::failed, this, [this, currFetcher] {
			mqttFetcherFinished(currFetcher, false);
		});
		connect(currFetcher, &GuiPluginMqttFetcher::succeeded, this, [this, currFetcher] {
			mqttFetcherFinished(currFetcher, true);
		});
	}

	if (m_mqttFetchers.size() > 0) {
		// note: we don't start the first fetcher immediately
		// after construction in the loop above, otherwise
		// if the producer reports that all chunk items
		// for that plugin is already synchronised,
		// the succeeded() handling will be run BEFORE that
		// loop finishes populating the m_mqttFetchers array.
		// so, we start the fetcher now, after populating that array.
		m_mqttFetchers.first()->start();
	} else {
		// Nothing new or changed to fetch: the plugins are those already fetched, if any.
		initMqttPlugins(enabled);
	}
}

void GuiPluginLoader::initMqttPlugins(const QStringList &enabled)
{
	m_pluginDirData.clear();
	for (const QString &name : enabled) {
		const auto plugin = m_mqttPlugins.constFind(name);
		if (plugin != m_mqttPlugins.cend()) {
			m_pluginDirData.insert(plugin->path, QStringList() << plugin->json);
		}
	}
	// populatePlugins() follows only if the plugins' JSON changed.
	initPlugins();
}

void GuiPluginLoader::abandonMqttFetches()
{
	qDeleteAll(m_mqttFetchers);
	m_mqttFetchers.clear();
}

QMap<QString, QString> GuiPluginLoader::enabledCustomisationsFrom(VeQItem *applistItem) const
{
	QMap<QString, QString> enabledCustomisations;
	if (!applistItem) {
		return enabledCustomisations;
	}
	const QVariantList applistValue = applistItem->getValue().toList();
	for (const QVariant &v : applistValue) {
		const QVariantMap map = v.toMap();
		const QString name = map.value(QStringLiteral("name")).toString();
		const QString sha256 = map.value(QStringLiteral("sha256")).toString();
		if (name.isEmpty() || sha256.isEmpty()) {
			qCWarning(venusGui) << "Ignoring gui plugin list entry without a name and sha256:" << v;
			continue;
		}
		enabledCustomisations.insert(name, sha256);
	}
	return enabledCustomisations;
}

void GuiPluginLoader::mqttFetcherFinished(GuiPluginMqttFetcher *fetcher, bool succeeded)
{
	m_mqttFetchers.removeOne(fetcher);
	if (succeeded) {
		m_mqttPlugins.insert(fetcher->name(), { fetcher->sha256(), fetcher->pluginPath(),
				QString::fromUtf8(fetcher->data()) });
	} else {
		qCWarning(venusGui) << "Failed to load plugin: " << fetcher->name() << " from MQTT";
	}
	fetcher->deleteLater();
	if (!m_mqttFetchers.isEmpty()) {
		m_mqttFetchers.first()->start();
		return;
	}
	if (succeeded) {
		qCInfo(venusGui) << "All plugin data loaded, attempting to initialise...";
	} else {
		qCInfo(venusGui) << "All other plugin data loaded, attempting to initialise...";
	}
	applyFetchedMqttPlugins();
}

void GuiPluginLoader::applyFetchedMqttPlugins()
{
	BackendConnection *backend = BackendConnection::create();
	if (backend->state() != BackendConnection::Ready
			|| backend->type() != BackendConnection::MqttSource) {
		return;
	}
	VeQItem *guiCustomizations = backend->producer() && backend->producer()->services()
			? backend->producer()->services()->itemChildren().value(QStringLiteral("GuiCustomizations"))
			: nullptr;
	VeQItem *applistItem = guiCustomizations
			? guiCustomizations->itemChildren().value(QStringLiteral("Applist"))
			: nullptr;
	if (!guiCustomizations || !applistItem) {
		initMqttPlugins({});
		return;
	}
	if (applistItem->getState() != VeQItem::Synchronized) {
		// The Applist is not synchronized, so leave the loaded plugins unchanged.
		return;
	}
	// The enabled list may have changed since this fetch started. Do not start another
	// fetch from here, because its failure would call this function again.
	initMqttPlugins(enabledCustomisationsFrom(applistItem).keys());
}

GuiPluginMqttFetcher::GuiPluginMqttFetcher(const QString &name, const QString &sha256, VeQItem *pluginBaseItem, VeQItem *pluginInfoItem, QObject *parent)
	: QObject(parent), m_name(name), m_sha256(sha256), m_pluginBaseItem(pluginBaseItem), m_pluginInfoItem(pluginInfoItem), m_timeout(this)
{
	m_timeout.setInterval(15000);
	m_timeout.setSingleShot(true);
	connect(&m_timeout, &QTimer::timeout, this, &GuiPluginMqttFetcher::timeout);
}

void GuiPluginMqttFetcher::start()
{
	m_timeout.start();
	if (!m_pluginBaseItem || !m_pluginInfoItem) {
		qCWarning(venusGui) << "Invalid info VeQItem specified, cannot fetch plugin data from MQTT:" << m_name;
		m_timeout.stop();
		m_finished = true;
		Q_EMIT failed();
		return;
	}

	const QVariantMap values = m_pluginInfoItem->getValue().toMap();
	m_chunkCount = values.value(QStringLiteral("chunk_count")).toInt();
	if (m_chunkCount <= 0) {
		qCWarning(venusGui) << "Plugin" << m_name << "info item has no chunk_count";
		m_timeout.stop();
		m_finished = true;
		Q_EMIT failed();
		return;
	}

	qCInfo(venusGui) << "Fetching" << m_chunkCount << "chunks from MQTT path" << m_pluginBaseItem->uniqueId() << "for plugin" << m_name;
	VeQItem *chunksItem = m_pluginBaseItem->itemGetOrCreate(QStringLiteral("Chunks"));
	for (int i = 0; i < m_chunkCount; ++i) {
		VeQItem *chunkItem = chunksItem->itemGetOrCreate(QStringLiteral("%1").arg(i));
		// The item may still hold a chunk of an earlier version of the plugin. Clear it, so that
		// only the reply to the request below is used.
		chunkItem->produceValue(QVariant(), VeQItem::Requested);
		m_chunkItems.insert(i, qMakePair(chunkItem, QByteArray())); // clear all chunks.
	}

	// now (re)load all chunks.  We have to do it in a separate loop
	// otherwise if the backend reports a chunk item as already synchronised,
	// we would not have cleared subsequent entries in the m_chunkItems map.
	for (int i = 0; i < m_chunkCount; ++i) {
		VeQItem *chunkItem = m_chunkItems.value(i).first.data();
		if (!chunkItem) {
			// should be impossible, but if not, timeout will catch this case.
			continue;
		}
		connect(chunkItem, &VeQItem::stateChanged, this,
			[this, i, chunkItem] {
				if (chunkItem->getState() == VeQItem::Synchronized) {
					chunkValueChanged(chunkItem, i, chunkItem->getValue());
				}
			});
		const QVariant value = chunkItem->getValue(true); // force reload.
		if (chunkItem->getState() == VeQItem::Synchronized) {
			chunkValueChanged(chunkItem, i, value);
		}
	}
}

void GuiPluginMqttFetcher::timeout()
{
	int receivedCount = 0;
	QStringList missingIndices;
	for (auto it = m_chunkItems.cbegin(); it != m_chunkItems.cend(); ++it) {
		if (it.value().second.isEmpty()) {
			missingIndices.append(QString::number(it.key()));
		} else {
			++receivedCount;
		}
	}

	if (missingIndices.isEmpty() && !m_chunkItems.isEmpty()) {
		qCWarning(venusGui) << "Plugin" << m_name << "fetch timed out:"
			<< "all" << m_chunkCount << "chunks received but sha256 never matched"
			<< "(expected" << m_sha256 << ")";
	} else {
		qCWarning(venusGui) << "Plugin" << m_name << "fetch timed out:"
			<< "received" << receivedCount << "of" << m_chunkCount << "chunks;"
			<< "missing chunk indices:" << (missingIndices.isEmpty() ? QStringLiteral("<none>") : missingIndices.join(QStringLiteral(", ")));
	}

	m_timeout.stop();
	m_finished = true;
	Q_EMIT failed();
}

void GuiPluginMqttFetcher::chunkValueChanged(VeQItem *chunkItem, int chunkNbr, const QVariant &value)
{
	if (!chunkItem || m_finished) {
		return;
	}

	const QByteArray base64Data = value.toMap().value(QStringLiteral("base64")).toString().toUtf8();
	if (!base64Data.isEmpty()) {
		qCDebug(venusGui) << "Plugin" << m_name << "chunk" << chunkNbr << "received:" << base64Data.size() << "bytes";
		m_chunkItems.insert(chunkNbr, qMakePair(chunkItem, base64Data));
		checkFinished();
	} else {
		// Value arrived but contains no "base64" key — log the raw type so the format can be diagnosed.
		qCWarning(venusGui) << "Plugin" << m_name << "received unparseable chunk" << chunkItem->uniqueId()
			<< "- value type:" << value.typeName() << "value:" << value;
	}
}

void GuiPluginMqttFetcher::checkFinished()
{
	// now check to see whether we have all chunks loaded.
	// if so, we can assemble the complete plugin.
	bool haveAllChunks = true;
	const QList<int> chunkNbrs = m_chunkItems.keys();
	for (const int &chunkNbr : chunkNbrs) {
		const QPair<QPointer<VeQItem>, QByteArray> &chunk(m_chunkItems[chunkNbr]);
		if (chunk.second.isEmpty()) {
			haveAllChunks = false;
			break;
		}
	}

	if (!haveAllChunks) {
		return;
	}

	// Decode each chunk, and append to the final data.
	// We rely on sorted nature of QMap, starting from the zeroth chunk...
	QByteArray assembled;
	for (const int &chunkNbr : chunkNbrs) {
		const QPair<QPointer<VeQItem>, QByteArray> &chunk(m_chunkItems[chunkNbr]);
		const QByteArray chunkData = QByteArray::fromBase64(chunk.second);
		if (chunkData.isEmpty()) {
			qCWarning(venusGui) << "Unable to decode chunk: " << chunkNbr << "of plugin: " << m_name;
			m_timeout.stop();
			m_finished = true;
			Q_EMIT failed();
			return;
		}

		assembled += chunkData;
	}

	// Check that the sha256 sum matches our assembled data.
	const QString hash = QString::fromUtf8(QCryptographicHash::hash(assembled, QCryptographicHash::Sha256).toHex());
	if (m_sha256.compare(hash, Qt::CaseInsensitive) != 0) {
		qCWarning(venusGui) << "Plugin" << m_name << "sha256 mismatch (got" << hash << "expected" << m_sha256 << ")";
		m_timeout.stop();
		m_finished = true;
		Q_EMIT failed();
		return;
	}

	// Success.
	m_timeout.stop();
	m_finished = true;
	m_data = assembled;
	Q_EMIT succeeded();
}

void GuiPluginLoader::watchPluginDirs(const QString &appsDir)
{
	// first, clear the previously read plugin data.
	m_pluginDirData.clear();

	// second, delete any existing watcher.
	if (m_guiPluginDirsWatcher) {
		delete m_guiPluginDirsWatcher;
		m_guiPluginDirsWatcher = nullptr;
	}

	// third, construct the watcher if required.
	const QStringList pluginDirs = guiPluginDirs(appsDir);
	if (!pluginDirs.isEmpty()) {
		m_guiPluginDirsWatcher = new QFileSystemWatcher(pluginDirs, this);
		connect(m_guiPluginDirsWatcher, &QFileSystemWatcher::directoryChanged,
			this, &GuiPluginLoader::readFromFilesystem);
	}

	// fourth, read plugin data from each directory.
	for (const QString &dir : pluginDirs) {
		readFromFilesystem(dir);
	}

	// finally, queue up re-populating installed plugins from the data.
	// Note: we need to do this both in this function AND in readFromFilesystem()
	// in case (1) there are no valid pluginDirs now (e.g. all apps were disabled)
	// and in case (2) where pluginDirs didn't change but the content of one
	// particular pluginDir changed.
	m_invokeOnceTimer.start();
}

void GuiPluginLoader::readFromFilesystem(const QString &path)
{
	QDir pluginsDir(path);
	const QStringList files = pluginsDir.exists()
		? pluginsDir.entryList({ QStringLiteral("*.json") }, QDir::Files)
		: QStringList();

	QStringList plugins;
	for (const QString &file : files) {
		QFile f(pluginsDir.absoluteFilePath(file));
		if (f.open(QIODevice::ReadOnly)) {
			const QString plugin = QString::fromUtf8(f.readAll());
			if (!plugin.isEmpty()) {
				plugins.append(plugin);
			}
		}
	}

	if (plugins.size()) {
		m_pluginDirData.insert(path, plugins);
	}

	m_invokeOnceTimer.start();
}

void GuiPluginLoader::initPlugins()
{
	qCInfo(venusGui) << "About to initialise plugins due to filesystem or MQTT trigger";
	QStringList allPlugins;
	for (const QStringList &pluginData : std::as_const(m_pluginDirData)) {
		allPlugins.append(pluginData);
	}

	// This will result in populatePlugins() being called.
	setPluginsJson(QStringLiteral("[ %1 ]").arg(allPlugins.join(QChar(','))));
}

void GuiPluginLoader::setAppManagerServiceItem(VeQItem *serviceItem)
{
	if (serviceItem == m_appManagerItem) {
		return;
	}
	if (m_appManagerItem) {
		m_appManagerItem->disconnect(this);
		for (VeQItem *valueItem : m_appManagerItem->itemChildren()) {
			valueItem->disconnect(this);
		}
	}
	if (m_gxAppsItem) {
		m_gxAppsItem->disconnect(this);
		for (VeQItem *appItem : m_gxAppsItem->itemChildren()) {
			appItem->disconnect(this);
			for (VeQItem *valueItem : appItem->itemChildren()) {
				valueItem->disconnect(this);
			}
		}
	}
	m_appManagerItem = serviceItem;
	m_gxAppsItem = serviceItem ? serviceItem->itemGetOrCreate(QStringLiteral("GxApps"), false) : nullptr;
	if (!serviceItem) {
		// venus-app-manager has stopped, so no app is in use.
		m_waitForAppManager = false;
	}
	if (m_appManagerItem) {
		for (VeQItem *valueItem : m_appManagerItem->itemChildren()) {
			watchAppManagerValue(valueItem);
		}
		connect(m_appManagerItem, &VeQItem::childAdded, this, &GuiPluginLoader::watchAppManagerValue);
	}
	if (m_gxAppsItem) {
		for (VeQItem *appItem : m_gxAppsItem->itemChildren()) {
			watchApp(appItem);
		}
		connect(m_gxAppsItem, &VeQItem::childAdded, this, &GuiPluginLoader::watchApp);
		connect(m_gxAppsItem, &VeQItem::childRemoved, this, &GuiPluginLoader::appsChanged);
	}
	appsChanged();
}

void GuiPluginLoader::watchAppManagerValue(VeQItem *valueItem)
{
	// venus-app-manager publishes /Mode with its apps.
	if (valueItem->id() == QLatin1String("Mode")) {
		connect(valueItem, &VeQItem::valueChanged, this, &GuiPluginLoader::appsChanged, Qt::UniqueConnection);
		appsChanged();
	}
}

void GuiPluginLoader::watchApp(VeQItem *appItem)
{
	for (VeQItem *valueItem : appItem->itemChildren()) {
		watchAppValue(valueItem);
	}
	connect(appItem, &VeQItem::childAdded, this, &GuiPluginLoader::watchAppValue, Qt::UniqueConnection);
	connect(appItem, &VeQItem::childRemoved, this, &GuiPluginLoader::appsChanged, Qt::UniqueConnection);
	appsChanged();
}

void GuiPluginLoader::watchAppValue(VeQItem *valueItem)
{
	if (valueItem->id() == QLatin1String("Name") || valueItem->id() == QLatin1String("Enable")) {
		connect(valueItem, &VeQItem::valueChanged, this, &GuiPluginLoader::appsChanged, Qt::UniqueConnection);
		appsChanged();
	}
}

void GuiPluginLoader::appsChanged()
{
	m_appsChangedTimer.start();
}

void GuiPluginLoader::backendStateChanged()
{
	if (!m_backendWasReady && BackendConnection::create()->state() == BackendConnection::Ready) {
		m_backendWasReady = true;
		// The ready backend has the services that are running, but venus-app-manager might not
		// have published its apps yet, such as while its D-Bus values are fetched. Until it
		// publishes /Mode, the plugins are not loaded. The mock backend sets its values at once.
		// If venus-app-manager starts later, its apps are followed as they are published.
		m_waitForAppManager = m_appManagerItem
				&& BackendConnection::create()->type() != BackendConnection::MockSource;
		// Time the wait from now, not from start-up, so that a backend that is slow to become
		// ready does not use up the wait.
		if (m_waitForAppManager && !m_appsKnown) {
			m_appsTimeoutTimer.start();
		}
	}
	appsChanged();
}

bool GuiPluginLoader::appsPending() const
{
	if (!m_backendWasReady) {
		return true;
	}
	if (!m_waitForAppManager) {
		return false;
	}
	VeQItem *modeItem = m_appManagerItem ? m_appManagerItem->itemGet(QStringLiteral("Mode")) : nullptr;
	return !modeItem || !modeItem->getValue().isValid();
}

void GuiPluginLoader::stopWaitingForApps()
{
	m_appsKnown = true;
	m_appsTimeoutTimer.stop();
	if (m_populatePending) {
		populatePlugins();
	}
}

QSet<QString> GuiPluginLoader::enabledAppIds() const
{
	QSet<QString> appIds;
	if (!m_gxAppsItem) {
		return appIds;
	}
	for (VeQItem *appItem : m_gxAppsItem->itemChildren()) {
		// An app is listed once it has a Name, which is all that a corrupt app has. Its Enable is
		// 1 while it is in use. It is 0 while the app is turned off, updated or removed, or
		// corrupt, and is not published in safe mode.
		VeQItem *nameItem = appItem->itemGet(QStringLiteral("Name"));
		VeQItem *enableItem = appItem->itemGet(QStringLiteral("Enable"));
		if (nameItem && nameItem->getValue().isValid()
				&& enableItem && enableItem->getValue().toInt() == 1) {
			appIds.insert(appItem->id());
		}
	}
	return appIds;
}

bool GuiPluginLoader::isExampleOrTestAppId(const QString &appId)
{
	return appId == QLatin1String("guiv2examples") || appId == QLatin1String("guiv2tests");
}

QString GuiPluginLoader::checkRequiredGuiPluginsVersion(const QJsonValue &value)
{
	return checkRequiredModuleVersion(value, QStringLiteral("requiredGuiPluginsVersion"),
			QStringLiteral("Victron.GuiPlugins"), GuiPluginsModuleMajorVersion, GuiPluginsModuleMinorVersion);
}

QString GuiPluginLoader::checkPluginName(const QString &name)
{
	// The compiler uses the same rule. See plugin_name_error() in gui-v2-plugin-compiler.py.
	static const QRegularExpression re(QRegularExpression::anchoredPattern(
			QStringLiteral("([A-Za-z][A-Za-z0-9]{0,31})\\.[A-Za-z][A-Za-z0-9]{0,31}")));
	const QRegularExpressionMatch match = re.match(name);
	if (!match.hasMatch()) {
		return QStringLiteral("plugin name must be <AppId>.<PluginName>, where each part starts with a "
				"letter, contains only letters and digits, and is at most 32 characters");
	}
	const QString appId = match.captured(1);
	if (!s_acceptExampleAndTestAppIds && isExampleOrTestAppId(appId)) {
		return QStringLiteral("the app ID %1 is only for example and test plugins, which only a Debug "
				"build or a test loads").arg(appId);
	}
	return QString();
}

void GuiPluginLoader::setAcceptExampleAndTestAppIds(bool accept)
{
	s_acceptExampleAndTestAppIds = accept;
}

QString GuiPluginLoader::checkRequiredBrandingVersion(const QJsonValue &value)
{
	return checkRequiredModuleVersion(value, QStringLiteral("requiredBrandingVersion"),
			QStringLiteral("Victron.Branding"),
			Victron::BrandingModuleMajorVersion, Victron::BrandingModuleMinorVersion);
}

GuiPluginIntegration::GuiPluginIntegration(
		const QString &pluginName,
		GuiPluginLoader::IntegrationType type,
		const QUrl &url,
		const QString &productId,
		const QString &title,
		const QUrl &icon,
		GuiPluginLoader::QuickAccessPaneCardType cardType)
	: m_pluginName(pluginName)
	, m_type(type)
	, m_url(url)
	, m_productId(productId)
	, m_title(title)
	, m_icon(icon)
	, m_cardType(cardType)
{
}

QVector<GuiPluginIntegration> GuiPluginLoader::parseIntegrations(const QJsonObject &plugin, const QString &pluginName)
{
	QVector<GuiPluginIntegration> integrations;
	const QJsonArray pluginIntegrations = plugin.value(QStringLiteral("integrations")).toArray();
	const QString guiPluginsVersionProblem
			= checkRequiredGuiPluginsVersion(plugin.value(QStringLiteral("requiredGuiPluginsVersion")));
	const QString brandingVersionProblem
			= checkRequiredBrandingVersion(plugin.value(QStringLiteral("requiredBrandingVersion")));
	for (qsizetype j = 0; j < pluginIntegrations.size(); ++j) {
		const QJsonValue iv = pluginIntegrations[j];
		if (!iv.isObject()) {
			qCWarning(venusGui) << "Ignoring integration at index" << j << "in plugin" << pluginName;
			continue;
		}

		// each entry in the integrations array looks like one of the following:
		// {
		//     type: 1, // settings page, opened from the plugin's app under Settings/Integrations/Apps
		//     url: "qrc:/AppName/SettingsPage.qml"
		// },
		// {
		//     type: 2, // device list settings page integration
		//     productId: "prodId",
		//     title: "AppName_some_title_translation_id", // or a string, if no translations...
		//     url: "qrc/AppName/CustomInjectionPage.qml"
		// },
		// {
		//     type: 3, // new navigation page
		//     icon: "qrc:/AppName/icon.svg",
		//     url: "qrc:/AppName/CustomNavPage.qml",
		//     location: 5 // optional, NavigationPageLocation; omitted means BeforeNotifications
		// },
		// {
		//     type: 4, // new quick access pane
		//     icon: "qrc:/AppName/icon.png",
		//     url: "qrc:/AppName/CustomCardsPage.qml"
		// },
		// {
		//     type: 5, // new card within a quick access pane
		//     cardType: 1/2/ ... 1 = controls card, 2 = switches card, ...
		//     url: "qrc:/AppName/CustomCard.qml"
		// },
		// {
		//     type: 6, // custom branding
		//     url: "qrc:/AppName/Branding.qml"
		// }

		const QJsonObject integration = iv.toObject();
		const int integrationType = integration.value(QStringLiteral("type")).toInt(0);
		const QString integrationUrl = integration.value(QStringLiteral("url")).toString();
		const QString integrationProductId = integration.value(QStringLiteral("productId")).toString();
		const QString integrationTitle = integration.value(QStringLiteral("title")).toString();
		const QString integrationIcon = integration.value(QStringLiteral("icon")).toString();
		const QString integrationIconActive = integration.value(QStringLiteral("iconActive")).toString();
		const int integrationCardType = integration.value(QStringLiteral("cardType")).toInt(0);

		const bool invalidType = integrationType <= GuiPluginLoader::InvalidIntegrationType
				|| integrationType > GuiPluginLoader::Branding;
		const bool missingDeviceListFields = integrationType == GuiPluginLoader::DeviceListSettingsPage
				&& (integrationProductId.isEmpty() || integrationTitle.isEmpty());
		const bool missingIcon = (integrationType == GuiPluginLoader::NavigationPage
				|| integrationType == GuiPluginLoader::QuickAccessPane)
				&& integrationIcon.isEmpty();
		const bool invalidCardType = integrationType == GuiPluginLoader::QuickAccessPaneCard
				&& integrationCardType != GuiPluginLoader::ControlsCard
				&& integrationCardType != GuiPluginLoader::SwitchesCard;
		GuiPluginLoader::NavigationPageLocation integrationLocation = GuiPluginLoader::InvalidNavigationPageLocation;
		QString locationReason;
		const bool invalidLocation = integrationType == GuiPluginLoader::NavigationPage
				&& !readNavigationPageLocation(integration, &integrationLocation, &locationReason);
		QString reservedNameReason;
		const bool reservedPageName = integrationType == GuiPluginLoader::NavigationPage
				&& navigationPageFileNameIsReserved(integrationUrl, &reservedNameReason);
		if (invalidType || missingDeviceListFields || missingIcon || invalidCardType
				|| invalidLocation || reservedPageName || integrationUrl.isEmpty()) {
			QStringList reasons;
			if (invalidType)              reasons << QStringLiteral("invalid type");
			if (missingDeviceListFields)  reasons << QStringLiteral("missing productId or title");
			if (missingIcon)              reasons << QStringLiteral("missing icon");
			if (invalidCardType)          reasons << QStringLiteral("invalid cardType");
			if (invalidLocation)          reasons << locationReason;
			if (reservedPageName)         reasons << reservedNameReason;
			if (integrationUrl.isEmpty()) reasons << QStringLiteral("missing url");
			qCWarning(venusGui).noquote() << "Ignoring invalid integration at index" << j << "in plugin" << pluginName
				<< "- type:" << integrationType
				<< "url:" << (integrationUrl.isEmpty() ? QStringLiteral("<missing>") : integrationUrl)
				<< "-" << reasons.join(QStringLiteral(", "));
			continue;
		}

		if (!guiPluginsVersionProblem.isEmpty()) {
			qCWarning(venusGui).noquote() << "Ignoring integration at index" << j << "in plugin" << pluginName
				<< "- type:" << integrationType << "-" << guiPluginsVersionProblem;
			continue;
		}

		if (integrationType == GuiPluginLoader::Branding && !brandingVersionProblem.isEmpty()) {
			qCWarning(venusGui).noquote() << "Ignoring the branding integration in plugin" << pluginName
				<< "-" << brandingVersionProblem;
			continue;
		}

		const bool isDeviceList = integrationType == GuiPluginLoader::DeviceListSettingsPage;
		const bool isNavigationPage = integrationType == GuiPluginLoader::NavigationPage;
		const bool hasIcon = isNavigationPage || integrationType == GuiPluginLoader::QuickAccessPane;
		const bool isCard = integrationType == GuiPluginLoader::QuickAccessPaneCard;
		GuiPluginIntegration parsed(
				pluginName,
				static_cast<GuiPluginLoader::IntegrationType>(integrationType),
				QUrl(integrationUrl),
				isDeviceList ? integrationProductId : QString(),
				(isDeviceList || hasIcon) ? integrationTitle : QString(),
				hasIcon ? QUrl(integrationIcon) : QUrl(),
				isCard ? static_cast<GuiPluginLoader::QuickAccessPaneCardType>(integrationCardType)
						: GuiPluginLoader::InvalidCardType);
		if (hasIcon && !integrationIconActive.isEmpty()) {
			parsed.m_iconActive = QUrl(integrationIconActive);
		}
		if (isNavigationPage) {
			parsed.m_location = integrationLocation;
		}
		integrations.append(parsed);
	}

	return integrations;
}

// A plugin that has a Branding integration may not have any other integration.
// Returns the reason to skip the plugin, or an empty string.
static QString exclusiveIntegrationMixReason(const QJsonArray &integrations)
{
	bool hasBranding = false;
	bool hasOther = false;
	for (const QJsonValue &value : integrations) {
		if (!value.isObject()) {
			continue;
		}
		const int type = value.toObject().value(QStringLiteral("type")).toInt(
				GuiPluginLoader::InvalidIntegrationType);
		if (type == GuiPluginLoader::Branding) {
			hasBranding = true;
		} else if (type == GuiPluginLoader::PluginSettingsPage
				|| type == GuiPluginLoader::DeviceListSettingsPage
				|| type == GuiPluginLoader::NavigationPage
				|| type == GuiPluginLoader::QuickAccessPane
				|| type == GuiPluginLoader::QuickAccessPaneCard) {
			hasOther = true;
		}
	}
	if (hasBranding && hasOther) {
		return QStringLiteral("a Branding integration cannot be combined with another integration");
	}
	return QString();
}

QVector<GuiPlugin> GuiPluginLoader::pluginsFromJson(const QString &pluginsJson)
{
	QVector<GuiPlugin> data;

	const QByteArray json = pluginsJson.toUtf8();
	const QJsonDocument doc = QJsonDocument::fromJson(json);
	const QJsonArray array = doc.array();

	qCInfo(venusGui) << "Populating plugins from array with length" << array.size();

	// each entry in the array looks like:
	// {
	//   name: "AppId.PluginName",
	//   version: "version",
	//   minRequiredVersion: "version",
	//   maxRequiredVersion: "version",
	//   requiredGuiPluginsVersion: "major.minor", // optional, only if the plugin uses Victron.GuiPlugins
	//   requiredBrandingVersion: "major.minor", // optional, only for custom branding plugins
	//   resource: "base64-encoded-rcc-file",
	//   translations: [ "qrc:/AppId.PluginName/AppId.PluginName_en.qm", ... ]
	//   integrations: [ ... ]
	// }

	for (qsizetype i = 0; i < array.size(); ++i) {
		const QJsonValue v = array[i];
		if (!v.isObject()) {
			qCWarning(venusGui) << "Ignoring non-object entry at plugin index" << i;
			continue;
		}

		const QJsonObject plugin = v.toObject();
		const QString pluginName = plugin.value(QStringLiteral("name")).toString();
		const QString nameProblem = checkPluginName(pluginName);
		if (!nameProblem.isEmpty()) {
			qCWarning(venusGui).noquote() << "Ignoring plugin with invalid name at index" << i
					<< ":" << (pluginName.isEmpty() ? QStringLiteral("<missing>") : pluginName)
					<< "-" << nameProblem;
			continue;
		}
		const QString pluginVersion = plugin.value(QStringLiteral("version")).toString();
		const QString pluginResource = plugin.value(QStringLiteral("resource")).toString();
		const QByteArray pluginDecodedResource = QByteArray::fromBase64(pluginResource.toUtf8());
		if (pluginName.isEmpty()
				|| pluginVersion.isEmpty()
				|| pluginResource.isEmpty()
				|| pluginDecodedResource.isEmpty()
				|| !plugin.contains(QStringLiteral("integrations"))) {
			qCWarning(venusGui) << "Ignoring invalid plugin at index" << i
				<< "- name:" << (pluginName.isEmpty() ? QStringLiteral("<missing>") : pluginName)
				<< "version:" << (pluginVersion.isEmpty() ? QStringLiteral("<missing>") : pluginVersion)
				<< "resource:" << (pluginResource.isEmpty() ? QStringLiteral("<missing>") : pluginDecodedResource.isEmpty() ? QStringLiteral("<base64 decode failed>") : QStringLiteral("<ok>"))
				<< "integrations:" << (plugin.contains(QStringLiteral("integrations")) ? QStringLiteral("<present>") : QStringLiteral("<missing>"));
			continue;
		}

		bool foundClash = false;
		for (const GuiPlugin &p : std::as_const(data)) {
			if (pluginName == p.name()) {
				foundClash = true;
				break;
			}
		}
		if (foundClash) {
			qCWarning(venusGui) << "Ignoring clashing plugin at index" << i << ":" << pluginName;
			continue;
		}

		const QJsonValue iva = plugin.value(QStringLiteral("integrations"));
		if (!iva.isArray()) {
			qCWarning(venusGui) << "Ignoring plugin with invalid integrations at index" << i << ":" << pluginName;
			continue;
		}

		const QString mixReason = exclusiveIntegrationMixReason(iva.toArray());
		if (!mixReason.isEmpty()) {
			qCWarning(venusGui).noquote() << "Ignoring plugin" << pluginName << "at index" << i
					<< "-" << mixReason;
			continue;
		}

		const QVector<GuiPluginIntegration> integrations = parseIntegrations(plugin, pluginName);

		if (integrations.size() == 0) {
			qCWarning(venusGui) << "Ignoring plugin without integrations at index" << i << ":" << pluginName;
			continue;
		}

		GuiPlugin p;
		p.m_name = pluginName;
		p.m_color = determineColor(pluginName, data);
		p.m_version = pluginVersion;
		p.m_minRequiredVersion = plugin.value(QStringLiteral("minRequiredVersion")).toString();
		p.m_maxRequiredVersion = plugin.value(QStringLiteral("maxRequiredVersion")).toString();
		p.m_resource = pluginDecodedResource;
		p.m_integrations = integrations;
		// The resource is compared as it is decoded, so only the rest of the plugin is hashed.
		QJsonObject pluginWithoutResource = plugin;
		pluginWithoutResource.remove(QStringLiteral("resource"));
		p.m_sourceHash = QCryptographicHash::hash(QJsonDocument(pluginWithoutResource).toJson(QJsonDocument::Compact),
				QCryptographicHash::Sha256);

		const QJsonArray pluginTranslations = plugin.value(QStringLiteral("translations")).toArray();
		for (qsizetype t = 0; t < pluginTranslations.size(); ++t) {
			const QJsonValue tv = pluginTranslations.at(t);
			if (!tv.isString()) {
				qCWarning(venusGui) << "Ignoring invalid translation catalogue url for plugin at index" << i << ":" << pluginName;
				continue;
			}
			p.m_translations.append(QUrl(tv.toString()));
		}

		qCInfo(venusGui) << "Populated plugin at index" << i << ":" << pluginName;
		data.append(p);
	}

	return data;
}

void GuiPluginLoader::populatePlugins()
{
	// Until the apps that are in use are known, the plugins are not loaded.
	if (!m_appsKnown) {
		m_populatePending = true;
		return;
	}
	m_populatePending = false;

	// then, load the new data.
	QVector<GuiPlugin> data = pluginsFromJson(m_pluginsJson);

	// Only the plugins of an enabled app, or of the example and test apps, are loaded. The name
	// of a plugin from pluginsFromJson() is "<AppId>.<PluginName>".
	const QSet<QString> enabled = enabledAppIds();
	m_pluginAppIds.clear();
	data.removeIf([this, &enabled](const GuiPlugin &p) {
		const QString appId = p.m_name.section(QLatin1Char('.'), 0, 0);
		if (isExampleOrTestAppId(appId)) {
			return false;
		}
		m_pluginAppIds.insert(appId);
		if (!enabled.contains(appId)) {
			qCInfo(venusGui) << "Not loading plugin" << p.m_name << "as venus-app-manager does not list"
					<< "its app" << appId << "as enabled";
			return true;
		}
		return false;
	});
	m_loadedAppIds = enabled;
	m_loadedAppIds.intersect(m_pluginAppIds);

	bool firstTimeInit = m_busy;
	if (!m_busy) {
		m_busy = true;
		Q_EMIT busyChanged();
	}

	// A plugin whose JSON hasn't changed stays loaded: it keeps its registered resource and its
	// translation catalogues. Only the plugins that were removed or changed are unloaded, and only
	// the new or changed ones are loaded.
	QVector<GuiPlugin> removed;
	QVector<GuiPlugin> unchanged;
	for (const GuiPlugin &old : std::as_const(m_plugins)) {
		const auto same = std::find_if(data.cbegin(), data.cend(), [&old](const GuiPlugin &p) {
			return p.m_name == old.m_name && p.m_sourceHash == old.m_sourceHash && p.m_resource == old.m_resource;
		});
		if (same != data.cend()) {
			unchanged.append(old);
		} else {
			removed.append(old);
		}
	}
	for (const GuiPlugin &plugin : std::as_const(removed)) {
		unloadSinglePluginData(plugin);
	}
	// The branding is created again below, from whichever plugin provides it now. Without this,
	// every reload would leak a font registration.
	for (int fontId : std::as_const(m_brandingFontIds)) {
		QFontDatabase::removeApplicationFont(fontId);
	}
	m_brandingFontIds.clear();
	m_branding.clear();
	// The QML engine keeps a removed or changed plugin's compiled components under its qrc://
	// URLs, so it must forget them; a plugin that was only added needs no such clearing.
	if (!removed.isEmpty() && !firstTimeInit) {
		if (m_qmlEngine) {
			qCInfo(venusGui) << "Clearing QML component cache for plugin reload";
			m_qmlEngine->clearComponentCache();
		} else {
			qCWarning(venusGui) << "Cannot clear QML component cache on plugin reload: engine reference not set";
		}
	}

	if (!data.isEmpty()) {
		const QVector<GuiPlugin> prospects = data;
		data.clear();
		for (GuiPlugin p : prospects) {
			const auto old = std::find_if(unchanged.cbegin(), unchanged.cend(), [&p](const GuiPlugin &u) {
				return u.m_name == p.m_name;
			});
			if (old != unchanged.cend()) {
				// The registered resource is the old one's data.
				p.m_resource = old->m_resource;
				data.append(p);
			} else if (loadPluginData(p)) {
				qCInfo(venusGui) << "Successfully loaded data for plugin:" << p.name();
				data.append(p);
			} else {
				qCWarning(venusGui) << "Failed to load data for plugin:" << p.name();
			}
		}
	}

	// Branding objects can only be created, and cards compiled, once the QML engine is known.
	if (m_qmlEngine) {
		loadBrandingAndCards(&data);
	} else {
		m_brandingAndCardsPending = std::any_of(data.cbegin(), data.cend(), [](const GuiPlugin &p) {
			return std::any_of(p.m_integrations.cbegin(), p.m_integrations.cend(), [](const GuiPluginIntegration &i) {
				return i.type() == GuiPluginLoader::Branding || i.type() == GuiPluginLoader::QuickAccessPaneCard;
			});
		});
	}

	if (!m_plugins.isEmpty() || !data.isEmpty()) {
		m_plugins = data;
		Q_EMIT pluginsChanged();
	}

	applyBranding();

	m_busy = false;
	Q_EMIT busyChanged();
}

bool GuiPluginLoader::loadPluginData(const GuiPlugin &plugin)
{
	// Check that the running GUIv2 version satisfies the plugin's declared requirements.
	// Both boundaries are inclusive: minRequiredVersion <= guiv2 <= maxRequiredVersion.
	static const QVersionNumber guiv2Version(PROJECT_VERSION_MAJOR, PROJECT_VERSION_MINOR, PROJECT_VERSION_PATCH);

	auto parseVersion = [](const QString &raw) -> QVersionNumber {
		// Strip optional leading 'v'/'V' prefix (e.g. "v1.3.6" -> "1.3.6").
		const QString s = (raw.startsWith('v') || raw.startsWith('V')) ? raw.mid(1) : raw;
		return QVersionNumber::fromString(s);
	};

	if (!plugin.m_minRequiredVersion.isEmpty()) {
		const QVersionNumber minVer = parseVersion(plugin.m_minRequiredVersion);
		if (!minVer.isNull() && guiv2Version < minVer) {
			qCWarning(venusGui) << "Plugin" << plugin.name()
				<< "requires GUIv2 >=" << plugin.m_minRequiredVersion
				<< "but running" << guiv2Version.toString();
			return false;
		}
	}

	if (!plugin.m_maxRequiredVersion.isEmpty()) {
		const QVersionNumber maxVer = parseVersion(plugin.m_maxRequiredVersion);
		if (!maxVer.isNull() && guiv2Version > maxVer) {
			qCWarning(venusGui) << "Plugin" << plugin.name()
				<< "requires GUIv2 <=" << plugin.m_maxRequiredVersion
				<< "but running" << guiv2Version.toString();
			return false;
		}
	}

	// load the resource data.
	if (!QResource::registerResource(reinterpret_cast<const uchar*>(plugin.m_resource.constData()))) {
		qCWarning(venusGui) << "Unable to load resource data for plugin" << plugin.name();
		return false;
	}

	// load the translation catalogues. Custom branding plugins have none.
	if (plugin.translations().isEmpty()) {
		return true;
	}
	Language *languageSingleton = Language::create();
	QLocale::Language currentLanguage = languageSingleton->getCurrentLanguage();
	installPluginTranslatorForLanguage(plugin.name(), QLocale::English);
	if (currentLanguage != QLocale::English) {
		installPluginTranslatorForLanguage(plugin.name(), currentLanguage);
	}

	return true;
}

void GuiPluginLoader::unloadSinglePluginData(const GuiPlugin &plugin)
{
	QResource::unregisterResource(reinterpret_cast<const uchar*>(plugin.m_resource.constData()));
	const QHash<QLocale::Language, QTranslator*> hash(m_pluginTranslators.take(plugin.name()));
	for (QTranslator *t : hash.values()) {
		if (t) {
			QCoreApplication::removeTranslator(t);
			t->deleteLater();
		}
	}
	m_currentTranslators.remove(plugin.name());
}

QVector<GuiPlugin> GuiPluginLoader::enableFirstBrandingPlugin(
		QQmlEngine *engine,
		QVector<GuiPlugin> *plugins,
		QList<Victron::BrandingData> *branding,
		QList<int> *fontIds)
{
	QVector<GuiPlugin> removed;
	if (!plugins || !branding || !fontIds) {
		return removed;
	}
	branding->clear();

	bool brandingEnabled = false;
	for (auto it = plugins->begin(); it != plugins->end();) {
		const bool hasBranding = std::any_of(it->m_integrations.cbegin(), it->m_integrations.cend(),
				[](const GuiPluginIntegration &integration) {
			return integration.type() == Branding;
		});
		if (brandingEnabled && hasBranding) {
			qCWarning(venusGui).noquote() << QStringLiteral(
					"Refusing to enable branding plugin %1 as a prior branding plugin is already enabled")
					.arg(it->name());
			removed.append(*it);
			it = plugins->erase(it);
			continue;
		}

		QVector<GuiPluginIntegration> integrations;
		bool acceptedBranding = false;
		for (const GuiPluginIntegration &integration : std::as_const(it->m_integrations)) {
			if (integration.type() != Branding) {
				integrations.append(integration);
				continue;
			}
			if (acceptedBranding) {
				qCWarning(venusGui).noquote() << QStringLiteral(
						"Ignoring extra branding integration in plugin %1; only the first branding integration is used")
						.arg(it->name());
				continue;
			}
			const std::optional<Victron::BrandingData> snapshot = createBrandingSnapshot(
					engine, integration.url(), it->name(), fontIds);
			if (snapshot.has_value()) {
				branding->append(*snapshot);
				integrations.append(integration);
				acceptedBranding = true;
				brandingEnabled = true;
			} else {
				qCWarning(venusGui) << "Ignoring invalid branding integration in plugin" << it->name();
			}
		}

		if (integrations.isEmpty()) {
			qCWarning(venusGui) << "Ignoring plugin without valid integrations:" << it->name();
			removed.append(*it);
			it = plugins->erase(it);
		} else {
			it->m_integrations = integrations;
			++it;
		}
	}
	return removed;
}

void GuiPluginLoader::loadBrandingAndCards(QVector<GuiPlugin> *plugins)
{
	// loadPluginData() has already registered these plugins. Unload any that are not enabled,
	// or that are left without integrations.
	QVector<GuiPlugin> removed = enableFirstBrandingPlugin(
			m_qmlEngine, plugins, &m_branding, &m_brandingFontIds);
	removed += removeCardsThatCannotBeCompiled(m_qmlEngine, plugins);
	for (const GuiPlugin &plugin : std::as_const(removed)) {
		unloadSinglePluginData(plugin);
	}
}

void GuiPluginLoader::loadPendingBrandingAndCards()
{
	if (!m_brandingAndCardsPending || !m_qmlEngine) {
		return;
	}
	m_brandingAndCardsPending = false;
	QVector<GuiPlugin> plugins = m_plugins;
	loadBrandingAndCards(&plugins);
	m_plugins = plugins;
	Q_EMIT pluginsChanged();
	applyBranding();
}

void GuiPluginLoader::applyBranding()
{
	// The Branding files are read once the QML engine is known.
	if (m_brandingAndCardsPending) {
		return;
	}

	ThemeSingleton *theme = ThemeSingleton::create();
	if (!m_branding.isEmpty() || !theme->pluginBranding().isEmpty()) {
		theme->setPluginBranding(m_branding);
	}
}

QVector<GuiPlugin> GuiPluginLoader::removeCardsThatCannotBeCompiled(QQmlEngine *engine, QVector<GuiPlugin> *plugins)
{
	QVector<GuiPlugin> removed;
	if (!engine || !plugins) {
		return removed;
	}

	for (auto it = plugins->begin(); it != plugins->end();) {
		QVector<GuiPluginIntegration> integrations;
		for (const GuiPluginIntegration &integration : std::as_const(it->m_integrations)) {
			if (integration.type() == QuickAccessPaneCard) {
				// A file that is not local is still loading, so it is not checked, and the
				// pane hides the card if it fails to load.
				QQmlComponent component(engine, integration.url(), QQmlComponent::PreferSynchronous);
				if (component.isError()) {
					qCWarning(venusGui).noquote() << QStringLiteral(
							"Ignoring card that cannot be compiled in plugin %1: %2")
							.arg(it->name(), component.errorString().trimmed());
					continue;
				}
			}
			integrations.append(integration);
		}

		if (integrations.size() == it->m_integrations.size()) {
			++it;
		} else if (integrations.isEmpty()) {
			qCWarning(venusGui) << "Ignoring plugin without valid integrations:" << it->name();
			removed.append(*it);
			it = plugins->erase(it);
		} else {
			it->m_integrations = integrations;
			++it;
		}
	}
	return removed;
}

std::optional<Victron::BrandingData> GuiPluginLoader::createBrandingSnapshot(
		QQmlEngine *engine, const QUrl &url, const QString &pluginName, QList<int> *fontIds)
{
	if (!engine) {
		qCWarning(venusGui) << "Cannot load branding for plugin" << pluginName << ": no QML engine";
		return std::nullopt;
	}

	warnAboutBrandingImports(url, pluginName);

	QQmlComponent component(engine, url, QQmlComponent::PreferSynchronous);
	if (component.isLoading()) {
		qCWarning(venusGui) << "Cannot load branding for plugin" << pluginName << ":" << url << "is not local";
		return std::nullopt;
	}
	std::unique_ptr<QObject> object(component.isReady() ? component.create() : nullptr);
	if (!object) {
		qCWarning(venusGui).noquote() << "Cannot load branding for plugin" << pluginName << ":" << component.errorString();
		return std::nullopt;
	}
	const Victron::Branding *branding = qobject_cast<Victron::Branding *>(object.get());
	if (!branding) {
		qCWarning(venusGui) << "Cannot load branding for plugin" << pluginName << ":" << url
				<< "does not declare a Branding object";
		return std::nullopt;
	}

	// Copy the values and destroy the object, so that no plugin object (or binding) stays alive.
	Victron::BrandingData data = branding->snapshot();
	object.reset();
	data.pluginName = pluginName;

	if (!checkAndResolveBrandingSnapshot(&data, url, fontIds)) {
		return std::nullopt;
	}
	return data;
}

bool GuiPluginLoader::checkAndResolveBrandingSnapshot(
		Victron::BrandingData *data, const QUrl &url, QList<int> *fontIds)
{
	const QString &pluginName = data->pluginName;

	for (int i = 0; i < Victron::BrandingData::ColorCount; ++i) {
		std::optional<QColor> &color = data->colors[i];
		if (color.has_value() && (!color->isValid() || color->alpha() != 255)) {
			qCWarning(venusGui) << "Ignoring branding color"
					<< Victron::BrandingData::colorPropertyName(static_cast<Victron::BrandingData::Color>(i))
					<< "in plugin" << pluginName << ": it must be opaque";
			color.reset();
		}
	}
	if (data->lightModeBackgroundFactor.has_value()) {
		const qreal factor = *data->lightModeBackgroundFactor;
		if (ColorDerivation::isValidLightModeBackgroundFactor(factor)) {
			// Rounded to thousandths, so that every platform computes the colors from the same value.
			data->lightModeBackgroundFactor = ColorDerivation::toLightModeBackgroundFactorThousandths(factor) / 1000.0;
		} else {
			qCWarning(venusGui) << "Ignoring branding light_mode_background_factor" << factor
					<< "in plugin" << pluginName << ": it must be more than 0 and at most 2";
			data->lightModeBackgroundFactor.reset();
		}
	}

	// URLs are relative to the Branding file.
	if (data->splashLogoIcon.has_value()) {
		data->splashLogoIcon = url.resolved(*data->splashLogoIcon);
	}
	if (data->splashLogoText.has_value()) {
		data->splashLogoText = url.resolved(*data->splashLogoText);
	}
	if (data->splashGaugeAnimation.has_value()) {
		data->splashGaugeAnimation = url.resolved(*data->splashGaugeAnimation);
	}
	if (data->splashGaugeAnimationLight.has_value()) {
		data->splashGaugeAnimationLight = url.resolved(*data->splashGaugeAnimationLight);
	}
	// Families are accepted only from files this plugin listed. A family that another
	// plugin registered, or that is only installed on the device, is not a substitute.
	QStringList registeredFamilies;
	QList<int> addedFontIds;
	if (data->fontFiles.has_value()) {
		QStringList resolvedFontFiles;
		for (const QString &fontFile : std::as_const(*data->fontFiles)) {
			const QUrl fontUrl = url.resolved(QUrl(fontFile));
			const QString path = localFilePath(fontUrl);
			const int fontId = path.isEmpty() ? -1 : QFontDatabase::addApplicationFont(path);
			if (fontId < 0) {
				qCWarning(venusGui) << "Cannot register branding font" << fontUrl << "in plugin" << pluginName;
				continue;
			}
			addedFontIds.append(fontId);
			registeredFamilies.append(QFontDatabase::applicationFontFamilies(fontId));
			resolvedFontFiles.append(fontUrl.toString());
		}
		data->fontFiles = resolvedFontFiles;
	}

	bool familyMissing = false;
	for (std::optional<QString> *family : { &data->fontFamily, &data->quantityFontFamily }) {
		if (!family->has_value()) {
			continue;
		}
		const QString registered = familyRegisteredByPlugin(registeredFamilies, **family);
		if (registered.isEmpty()) {
			qCWarning(venusGui) << "Ignoring branding in plugin" << pluginName
					<< ": font family" << **family << "is not provided by a font file in this plugin";
			familyMissing = true;
			continue;
		}
		*family = registered;
	}
	if (familyMissing) {
		// Do not leave this plugin's fonts registered: its custom branding is ignored.
		for (int fontId : std::as_const(addedFontIds)) {
			QFontDatabase::removeApplicationFont(fontId);
		}
		return false;
	}
	if (fontIds) {
		fontIds->append(addedFontIds);
	}
	return true;
}

bool GuiPluginLoader::installPluginTranslatorForLanguage(const QString &pluginName, QLocale::Language language)
{
	QHash<QLocale::Language, QTranslator*> &hash = m_pluginTranslators[pluginName];
	const bool alreadyLoaded = hash.contains(language);
	QTranslator *translator = alreadyLoaded
			? hash.value(language)
			: new QTranslator(this);

	if (!alreadyLoaded) {
		if (translator->load(
				QLocale(language),
				pluginName,
				QLatin1String("_"),
				QStringLiteral(":/%1").arg(pluginName))) {
			qCInfo(venusGui) << "Successfully loaded translations for locale" << QLocale(language).name() << "for plugin" << pluginName;
			hash.insert(language, translator);
		} else {
			qCWarning(venusGui) << "Unable to load translations for locale" << QLocale(language).name() << "for plugin" << pluginName;
			translator->deleteLater();
			return false;
		}
	}

	// On language change, uninstall the old catalogue (unless it was the fallback English one).
	QPointer<QTranslator> currTranslator = m_currentTranslators.value(pluginName);
	if (currTranslator.data() && currTranslator.data() != hash.value(QLocale::English)) {
		if (!QCoreApplication::removeTranslator(currTranslator.data())) {
			qCWarning(venusGui) << "Unable to remove old translator for locale" << QLocale(language).name() << "for plugin" << pluginName;
		}
		m_currentTranslators.remove(pluginName);
	}

	// English is the fallback catalogue, so we have special handling for it:
	// ensure we install it the first time it is loaded, but never after that.
	// All other languages need to be installed, as we will remove them on language change.
	if (language != QLocale::English || !alreadyLoaded) {
		if (!QCoreApplication::installTranslator(translator)) {
			qCWarning(venusGui) << "Unable to install translator for locale" << QLocale(language).name() << "for plugin" << pluginName;
			translator->deleteLater();
			if (hash.value(language) == translator) {
				hash.remove(language);
			}
			return false;
		}
	}

	m_currentTranslators.insert(pluginName, translator);

	return true;
}

QColor GuiPluginLoader::determineColor(const QString &pluginName, const QVector<GuiPlugin> &otherPlugins)
{
	static const QVector<QVector<QColor> > colors {
		{
			QColorConstants::Svg::darkcyan,
			QColorConstants::Svg::darkgoldenrod,
			QColorConstants::Svg::darkgreen,
			QColorConstants::Svg::darkgrey,
			QColorConstants::Svg::darkkhaki,
			QColorConstants::Svg::darkmagenta,
			QColorConstants::Svg::darkorchid,
			QColorConstants::Svg::darkred,
			QColorConstants::Svg::darksalmon,
			QColorConstants::Svg::darkseagreen,
			QColorConstants::Svg::darkturquoise
		},
		{
			QColorConstants::Svg::cyan,
			QColorConstants::Svg::goldenrod,
			QColorConstants::Svg::green,
			QColorConstants::Svg::grey,
			QColorConstants::Svg::khaki,
			QColorConstants::Svg::magenta,
			QColorConstants::Svg::orchid,
			QColorConstants::Svg::red,
			QColorConstants::Svg::salmon,
			QColorConstants::Svg::seagreen,
			QColorConstants::Svg::turquoise
		},
		{
			QColorConstants::Svg::lightsteelblue,
			QColorConstants::Svg::burlywood,
			QColorConstants::Svg::mediumspringgreen,
			QColorConstants::Svg::steelblue,
			QColorConstants::Svg::yellowgreen,
			QColorConstants::Svg::crimson,
			QColorConstants::Svg::deeppink,
			QColorConstants::Svg::mistyrose,
			QColorConstants::Svg::peachpuff,
			QColorConstants::Svg::olive,
			QColorConstants::Svg::aquamarine
		}
	};

	// Don't use qHash() because size_t has different number
	// of bits on armv7 vs aarch64 vs x86_64 etc
	// so we would end up with different colours on CerboGX
	// and WebAssembly versions, etc.
	// Instead, use a public-domain hash function which has
	// decent enough anti-collision properties for small strings.
	auto sdbmHash = [] (const QString &pluginName) -> quint32 {
		quint32 ret = 0;
		for (const QChar &c : pluginName) {
			ret = static_cast<quint32>(c.unicode()) + (ret << 6) + (ret << 16) - ret;
		}
		return ret;
	};

	const quint32 hash = sdbmHash(pluginName);
	const qsizetype idx = hash % colors[0].size();

	for (qsizetype i = 0; i < colors.size(); ++i) {
		const QColor wanted = colors[i][idx];
		bool alreadyUsed = false;
		for (const GuiPlugin &p : otherPlugins) {
			if (p.color() == wanted) {
				alreadyUsed = true;
				break;
			}
		}
		if (!alreadyUsed) {
			return wanted;
		}
	}

	return QColorConstants::Svg::yellow; // final fallback
}

GuiPluginIntegrationModel::GuiPluginIntegrationModel(QObject *parent)
	: QAbstractListModel(parent)
{
	GuiPluginLoader *singleton = GuiPluginLoader::create();
	connect(singleton, &GuiPluginLoader::pluginsChanged,
		this, &GuiPluginIntegrationModel::updateIntegrations);
}

int GuiPluginIntegrationModel::count() const
{
	return static_cast<int>(m_integrations.count());
}

QVariant GuiPluginIntegrationModel::data(const QModelIndex &index, int role) const
{
	const int row = index.row();

	if(row < 0 || row >= m_integrations.count()) {
		return QVariant();
	}
	switch (role)
	{
	case IntegrationRole:
		return QVariant::fromValue<GuiPluginIntegration>(m_integrations.at(row));
	case PluginNameRole:
		return QVariant(m_integrations.at(row).pluginName());
	case PluginColorRole:
		return QVariant(GuiPluginLoader::create()->plugin(m_integrations.at(row).pluginName()).color());
	case TitleRole:
	case SourceTitleRole:
		return QVariant(m_integrations.at(row).title());
	case ProductIdRole:
		return QVariant(m_integrations.at(row).productId());
	case IconRole:
		return QVariant(m_integrations.at(row).icon());
	case IconActiveRole:
		return QVariant(m_integrations.at(row).iconActive());
	case UrlRole:
		return QVariant(m_integrations.at(row).url());
	case TypeRole:
		return QVariant(m_integrations.at(row).type());
	case CardTypeRole:
		return QVariant(m_integrations.at(row).cardType());
	case LocationRole:
		return static_cast<int>(m_integrations.at(row).location());
	default:
		return QVariant();
	}
}

int GuiPluginIntegrationModel::rowCount(const QModelIndex &) const
{
	return static_cast<int>(m_integrations.count());
}

QHash<int, QByteArray> GuiPluginIntegrationModel::roleNames() const
{
	static const QHash<int, QByteArray> roles {
		{ IntegrationRole, "integration" },
		{ PluginNameRole, "pluginName" },
		{ PluginColorRole, "pluginColor" },
		{ TitleRole, "title" },
		{ ProductIdRole, "productId" },
		{ IconRole, "icon" },
		{ IconActiveRole, "iconActive" },
		{ UrlRole, "url" },
		{ TypeRole, "type" },
		{ CardTypeRole, "cardType" },
		{ LocationRole, "location" },
		{ SourceTitleRole, "sourceTitle" }
	};
	return roles;
}

void GuiPluginIntegrationModel::classBegin()
{
	m_complete = false;
}

void GuiPluginIntegrationModel::componentComplete()
{
	m_complete = true;
	updateIntegrations();
}

void GuiPluginIntegrationModel::updateIntegrations()
{
	if (!m_complete) {
		return;
	}

	QVector<GuiPluginIntegration> data;

	// grab all data from the singleton
	// and apply our filters.
	GuiPluginLoader *singleton = GuiPluginLoader::create();
	const QVector<GuiPlugin> plugins = singleton->plugins();
	for (const GuiPlugin &p : plugins) {
		const QVector<GuiPluginIntegration> integrations = p.integrations();
		for (const GuiPluginIntegration &i : integrations) {
			if ((m_type == GuiPluginLoader::InvalidIntegrationType || i.type() == m_type)
					&& (m_productId.isEmpty() || i.productId().compare(m_productId, Qt::CaseInsensitive) == 0)
					&& (m_cardType == GuiPluginLoader::InvalidCardType || i.cardType() == m_cardType)) {
				data.append(i);
			}
		}
	}

	// Same location stays in plugin-name then URL order. Other integration
	// types keep discovery order.
	if (m_type == GuiPluginLoader::NavigationPage) {
		std::stable_sort(data.begin(), data.end(), [](const GuiPluginIntegration &a, const GuiPluginIntegration &b) {
			if (a.location() != b.location()) {
				return a.location() < b.location();
			}
			const int nameOrder = QString::compare(a.pluginName(), b.pluginName(), Qt::CaseSensitive);
			if (nameOrder != 0) {
				return nameOrder < 0;
			}
			return QString::compare(a.url().toString(), b.url().toString(), Qt::CaseSensitive) < 0;
		});
	}

	// perform a model reset
	beginResetModel();
	m_integrations = data;
	endResetModel();
	Q_EMIT countChanged();
}

GuiPluginIntegration GuiPluginIntegrationModel::integrationAt(int index) const
{
	if (index < 0 || index >= m_integrations.count()) {
		return GuiPluginIntegration();
	}
	return m_integrations.at(index);
}

GuiPluginLoader::IntegrationType GuiPluginIntegrationModel::type() const
{
	return m_type;
}

void GuiPluginIntegrationModel::setType(GuiPluginLoader::IntegrationType t)
{
	if (m_type != t) {
		m_type = t;
		Q_EMIT typeChanged();
		updateIntegrations();
	}
}

QString GuiPluginIntegrationModel::productId() const
{
	return m_productId;
}

void GuiPluginIntegrationModel::setProductId(const QString &id)
{
	if (m_productId != id) {
		m_productId = id;
		Q_EMIT productIdChanged();
		updateIntegrations();
	}
}

GuiPluginLoader::QuickAccessPaneCardType GuiPluginIntegrationModel::cardType() const
{
	return m_cardType;
}

void GuiPluginIntegrationModel::setCardType(GuiPluginLoader::QuickAccessPaneCardType ct)
{
	if (m_cardType != ct) {
		m_cardType = ct;
		Q_EMIT cardTypeChanged();
		updateIntegrations();
	}
}

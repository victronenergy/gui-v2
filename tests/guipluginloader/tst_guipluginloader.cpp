/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include <QtQuickTest/quicktest.h>
#include <QQmlEngine>
#include <QQmlContext>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QFontDatabase>
#include <QPointer>

#include "testutils.h"
#include "guiplugins.h"

using Victron::VenusOS::GuiPlugin;
using Victron::VenusOS::GuiPluginIntegration;
using Victron::VenusOS::GuiPluginLoader;

// Runs the plugin loader's checks on a plugin entry, as the loader reads it from a compiled
// plugin's JSON file.
class GuiPluginLoaderTestHelper : public QObject
{
	Q_OBJECT

public:
	// The Victron.GuiPlugins module version, as "major.minor". CMakeLists.txt sets it.
	Q_INVOKABLE QString guiPluginsModuleVersion() const
	{
		return QStringLiteral("%1.%2").arg(VICTRON_GUIPLUGINS_VERSION_MAJOR).arg(VICTRON_GUIPLUGINS_VERSION_MINOR);
	}

	// Runs the loader's requiredGuiPluginsVersion check on the plugin entry in pluginJson.
	Q_INVOKABLE QString checkPluginName(const QString &name) const
	{
		return GuiPluginLoader::checkPluginName(name);
	}

	// The names of the plugins that pluginsFromJson() keeps from a JSON array.
	Q_INVOKABLE QVariantList pluginNamesFromJson(const QString &json) const
	{
		QVariantList names;
		const QVector<GuiPlugin> plugins = GuiPluginLoader::pluginsFromJson(json);
		for (const GuiPlugin &plugin : plugins) {
			names.append(plugin.name());
		}
		return names;
	}

	Q_INVOKABLE QString checkRequiredGuiPluginsVersion(const QString &pluginJson) const
	{
		const QJsonObject plugin = QJsonDocument::fromJson(pluginJson.toUtf8()).object();
		return GuiPluginLoader::checkRequiredGuiPluginsVersion(
				plugin.value(QStringLiteral("requiredGuiPluginsVersion")));
	}

	// The types of the integrations that the loader keeps from the plugin entry in pluginJson.
	Q_INVOKABLE QVariantList integrationTypes(const QString &pluginJson) const
	{
		const QJsonObject plugin = QJsonDocument::fromJson(pluginJson.toUtf8()).object();
		QVariantList types;
		for (const GuiPluginIntegration &integration
				: GuiPluginLoader::parseIntegrations(plugin, QStringLiteral("TestPlugin"))) {
			types.append(static_cast<int>(integration.type()));
		}
		return types;
	}

	// Runs branding, then Installer, as loadBrandingAndCards() does. Returns the plugins
	// that remain, the plugins that were removed, the copied Installer values, and warnings.
	Q_INVOKABLE QVariantMap loadBrandingAndInstaller(const QString &pluginsJson)
	{
		QJsonArray array = QJsonDocument::fromJson(pluginsJson.toUtf8()).array();
		for (qsizetype i = 0; i < array.size(); ++i) {
			if (!array.at(i).isObject()) {
				continue;
			}
			QJsonObject plugin = array.at(i).toObject();
			if (plugin.value(QStringLiteral("version")).toString().isEmpty()) {
				plugin.insert(QStringLiteral("version"), QStringLiteral("1.0.0"));
			}
			if (plugin.value(QStringLiteral("resource")).toString().isEmpty()) {
				plugin.insert(QStringLiteral("resource"), QStringLiteral("YQ=="));
			}
			array.replace(i, plugin);
		}
		const QString json = QString::fromUtf8(QJsonDocument(array).toJson(QJsonDocument::Compact));
		QVector<GuiPlugin> plugins = GuiPluginLoader::pluginsFromJson(json);
		QList<Victron::BrandingData> branding;
		QList<int> fontIds;
		Victron::VenusOS::InstallerData installer;
		QVector<GuiPlugin> removed;
		QStringList warnings;
		{
			WarningCapture capture;
			removed = GuiPluginLoader::enableFirstBrandingPlugin(m_engine, &plugins, &branding, &fontIds);
			removed += GuiPluginLoader::enableFirstInstallerPlugin(m_engine, &plugins, &installer);
			warnings = capture.warnings;
		}
		for (int fontId : fontIds) {
			QFontDatabase::removeApplicationFont(fontId);
		}

		QVariantList remainingPlugins;
		for (const GuiPlugin &plugin : plugins) {
			QVariantList types;
			for (const GuiPluginIntegration &integration : plugin.integrations()) {
				types.append(static_cast<int>(integration.type()));
			}
			remainingPlugins.append(QVariantMap{
				{ QStringLiteral("name"), plugin.name() },
				{ QStringLiteral("types"), types },
			});
		}
		QVariantList removedNames;
		for (const GuiPlugin &plugin : removed) {
			removedNames.append(plugin.name());
		}
		return {
			{ QStringLiteral("remaining"), remainingPlugins },
			{ QStringLiteral("removed"), removedNames },
			{ QStringLiteral("warnings"), warnings },
			{ QStringLiteral("brandingCount"), branding.size() },
			{ QStringLiteral("installer"), QVariantMap{
				{ QStringLiteral("active"), installer.active() },
				{ QStringLiteral("icon"), installer.icon().toString() },
				{ QStringLiteral("wordmark"), installer.wordmark().toString() },
				{ QStringLiteral("logo"), installer.logo().toString() },
				{ QStringLiteral("title"), installer.title() },
				{ QStringLiteral("contactName"), installer.contactName() },
				{ QStringLiteral("phone"), installer.phone() },
				{ QStringLiteral("email"), installer.email() },
				{ QStringLiteral("website"), installer.website() },
			}},
		};
	}

	// The locations of the navigation pages that the loader keeps.
	Q_INVOKABLE QVariantList navigationLocations(const QString &pluginJson) const
	{
		const QJsonObject plugin = QJsonDocument::fromJson(pluginJson.toUtf8()).object();
		QVariantList locations;
		for (const GuiPluginIntegration &integration
				: GuiPluginLoader::parseIntegrations(plugin, QStringLiteral("TestPlugin"))) {
			if (integration.type() == GuiPluginLoader::NavigationPage) {
				locations.append(static_cast<int>(integration.location()));
			}
		}
		return locations;
	}

public slots:
	void qmlEngineAvailable(QQmlEngine *engine)
	{
		m_engine = engine;
		engine->rootContext()->setContextProperty(QStringLiteral("GuiPluginLoaderTestHelper"), this);
	}

private:
	class WarningCapture
	{
	public:
		QStringList warnings;
		QtMessageHandler previous = nullptr;
		static WarningCapture *active;

		WarningCapture()
		{
			active = this;
			previous = qInstallMessageHandler(&WarningCapture::handle);
		}

		~WarningCapture()
		{
			qInstallMessageHandler(previous);
			if (active == this) {
				active = nullptr;
			}
		}

		static void handle(QtMsgType type, const QMessageLogContext &context, const QString &message)
		{
			if (active && type == QtWarningMsg && context.category
					&& QLatin1String(context.category) == QLatin1String("venus.gui")) {
				active->warnings.append(message);
			}
			if (active && active->previous) {
				active->previous(type, context, message);
			}
		}
	};

	QPointer<QQmlEngine> m_engine;
};

GuiPluginLoaderTestHelper::WarningCapture *GuiPluginLoaderTestHelper::WarningCapture::active = nullptr;

int main(int argc, char **argv)
{
	GuiPluginLoaderTestHelper helper;

	QTEST_SET_MAIN_SOURCE_PATH
	return quick_test_main_with_setup(argc, argv, "tst_guipluginloader",
			resolveTestSourceDir("guipluginloader", argv[0]).toLocal8Bit().constData(), &helper);
}

#include "tst_guipluginloader.moc"

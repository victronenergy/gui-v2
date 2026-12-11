/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#ifndef VICTRON_GUIV2_GUIPLUGINS_H
#define VICTRON_GUIV2_GUIPLUGINS_H

#include <veutil/qt/ve_qitem.hpp>

#include <QAbstractListModel>
#include <QUrl>
#include <QString>
#include <QStringList>
#include <QColor>
#include <QVector>
#include <QPointer>
#include <QMap>
#include <QSet>

#include <QTimer>

#include <QJsonObject>
#include <QJsonValue>
#include <QLocale>
#include <QTranslator>

#include <qqmlintegration.h>
#include <QQmlEngine>
#include <QQmlParserStatus>

#include <optional>

#include "branding.h"

class QFileSystemWatcher;
class QJsonObject;
class QJsonValue;

namespace Victron {
namespace VenusOS {

class GuiPlugin;
class GuiPluginIntegration;
class GuiPluginMqttFetcher;

// needs to be initialised before loading the UI.
class GuiPluginLoader : public QObject
{
	Q_OBJECT
	QML_ELEMENT
	QML_SINGLETON

	Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
	Q_PROPERTY(QString pluginsJson READ pluginsJson WRITE setPluginsJson NOTIFY pluginsJsonChanged)
	Q_PROPERTY(QVector<GuiPlugin> plugins READ plugins NOTIFY pluginsChanged)

public:
	enum IntegrationType {
		InvalidIntegrationType,
		PluginSettingsPage,
		DeviceListSettingsPage,
		NavigationPage,
		QuickAccessPane,
		QuickAccessPaneCard,
		Branding
	};
	Q_ENUM(IntegrationType)

	enum QuickAccessPaneCardType {
		InvalidCardType,
		ControlsCard,
		SwitchesCard
	};
	Q_ENUM(QuickAccessPaneCardType)

	// Gaps between the built-in navigation pages. The numeric values are the
	// plugin JSON contract and must not be renumbered. Zero is invalid, so a
	// missing or bad value is not treated as BeforeBoat. A missing location
	// defaults to BeforeNotifications. The name is a gap, not a visible button.
	enum NavigationPageLocation {
		InvalidNavigationPageLocation = 0,
		NavigationPageLocation_BeforeBoat = 1,
		NavigationPageLocation_BeforeBrief = 2,
		NavigationPageLocation_BeforeOverview = 3,
		NavigationPageLocation_BeforeLevels = 4,
		NavigationPageLocation_BeforeNotifications = 5,
		NavigationPageLocation_BeforeSettings = 6,
		NavigationPageLocation_AfterSettings = 7
	};
	Q_ENUM(NavigationPageLocation)

	static GuiPluginLoader* create(QQmlEngine *engine = nullptr, QJSEngine *jsEngine = nullptr);
	GuiPluginLoader() = delete;
	GuiPluginLoader(const GuiPluginLoader&) = delete;
	GuiPluginLoader& operator=(const GuiPluginLoader&) = delete;
	GuiPluginLoader(QQmlEngine *engine, QObject *parent);
	~GuiPluginLoader() override;

	bool busy() const;

	QString pluginsJson() const;
	void setPluginsJson(const QString &json);

	QVector<GuiPlugin> plugins() const;
	Q_INVOKABLE GuiPlugin plugin(const QString &name) const;

	// Checks the requiredGuiPluginsVersion value from a compiled plugin.
	// Returns an empty string if this build can load the plugin's pages,
	// or the reason it cannot. A missing value means no requirement.
	// The value must be a "major.minor" string, with the same major as the
	// Victron.GuiPlugins module and a minor that is not newer.
	static QString checkRequiredGuiPluginsVersion(const QJsonValue &value);

	// Checks a plugin name from a compiled plugin. Returns an empty string if
	// the name is valid, or the reason it is not. A valid name is
	// "<AppId>.<PluginName>", where each part starts with a letter, then
	// contains only letters and digits, and is at most 32 characters.
	// The plugin compiler uses the same rule. The app IDs of the
	// example and test plugins, guiv2examples and guiv2tests, are valid only
	// in a Debug build, or after setAcceptExampleAndTestAppIds(true).
	static QString checkPluginName(const QString &name);

	// Lets a test load the example and test plugins in any build: a unit test
	// program, or gui-v2 when it runs a UI test (--ui-test).
	static void setAcceptExampleAndTestAppIds(bool accept);

	// Reads plugin entries from a compiled-plugins JSON array. Skips an entry
	// that cannot be used, including one whose name is not valid, and one that
	// has a Branding integration together with another integration.
	// Does not load the plugin resources.
	static QVector<GuiPlugin> pluginsFromJson(const QString &json);

	// Creates the Branding object at url, copies the properties that it set,
	// destroys it, and passes the copy to checkAndResolveBrandingSnapshot().
	// Returns nullopt on error.
	static std::optional<Victron::BrandingData> createBrandingSnapshot(
			QQmlEngine *engine, const QUrl &url, const QString &pluginName, QList<int> *fontIds);

	// Enables the first custom branding plugin in *plugins (load order). A later plugin
	// that has a custom branding integration is removed and returned, so the caller can
	// unload it; its Branding file is not read. Replaces *branding with that
	// plugin's snapshot. Font ids from the snapshot are appended to *fontIds.
	// A Branding file that cannot be loaded does not count as enabled, so a later
	// custom branding plugin can still be enabled. A second custom branding integration on the
	// accepted plugin is not read.
	static QVector<GuiPlugin> enableFirstBrandingPlugin(
			QQmlEngine *engine,
			QVector<GuiPlugin> *plugins,
			QList<Victron::BrandingData> *branding,
			QList<int> *fontIds);

	// Logs a warning for each card that it removes. Does not catch a card that compiles but
	// cannot be created, or check a file that is not local. Removes and returns each plugin
	// that is left without integrations, so the caller can unload it.
	static QVector<GuiPlugin> removeCardsThatCannotBeCompiled(QQmlEngine *engine, QVector<GuiPlugin> *plugins);

	// Prepares the values copied from the Branding file at url for use:
	// - drops colors that are not opaque
	// - drops a light_mode_background_factor that is not more than 0 and at
	//   most 2, and rounds a valid one to thousandths
	// - resolves URLs against url, and registers font_files with QFontDatabase
	//   (the ids are appended to fontIds)
	// - rejects the snapshot if font_family or quantity_font_family is not a
	//   family that this plugin's own font files registered. A family from
	//   another plugin, or only installed on the device, is not used. Fonts
	//   registered before the rejection are removed and not appended to fontIds.
	// Returns false if the custom branding integration must be ignored. Logs a warning
	// for each value that it drops, and for a rejection.
	static bool checkAndResolveBrandingSnapshot(Victron::BrandingData *data, const QUrl &url, QList<int> *fontIds);

	// Checks the requiredBrandingVersion value from a compiled plugin.
	// Returns an empty string if this build can load the plugin's Branding
	// file, or the reason it cannot. A missing value means no requirement.
	// The value must be a "major.minor" string, with the same major as the
	// Victron.Branding module and a minor that is not newer.
	static QString checkRequiredBrandingVersion(const QJsonValue &value);

	// Returns the valid integrations of the plugin. If
	// checkRequiredGuiPluginsVersion() rejects requiredGuiPluginsVersion,
	// the integrations are left out. If checkRequiredBrandingVersion()
	// rejects requiredBrandingVersion, its custom branding integrations are left out.
	static QVector<GuiPluginIntegration> parseIntegrations(const QJsonObject &plugin, const QString &pluginName);

Q_SIGNALS:
	void busyChanged();
	void pluginsJsonChanged();
	void pluginsChanged();

private:
	void timeoutMqttPluginPaths();
	void triggerWatchMqttPluginPaths();
	void onEnabledCustomisationsSynchronized(VeQItem::State state);
	void watchMqttPluginPaths();
	void abandonMqttFetches();
	void mqttFetcherFinished(GuiPluginMqttFetcher *fetcher, bool succeeded);
	void applyFetchedMqttPlugins();
	QMap<QString, QString> enabledCustomisationsFrom(VeQItem *applistItem) const;
	void watchPluginDirs(const QString &appsDir);
	void readFromFilesystem(const QString &path);
	void initPlugins();
	void populatePlugins();
	void setAppManagerServiceItem(VeQItem *serviceItem);
	void watchAppManagerValue(VeQItem *valueItem);
	void watchApp(VeQItem *appItem);
	void watchAppValue(VeQItem *valueItem);
	void appsChanged();
	void backendStateChanged();
	// Whether the apps that are in use are not known yet: the backend is not ready, or
	// venus-app-manager was running when the backend became ready, and has not published its apps.
	bool appsPending() const;
	void stopWaitingForApps();
	// The IDs of the apps that venus-app-manager lists, and has enabled.
	QSet<QString> enabledAppIds() const;
	// Whether appId is guiv2examples or guiv2tests, whose plugins are loaded whether or not
	// venus-app-manager lists their app.
	static bool isExampleOrTestAppId(const QString &appId);
	static QColor determineColor(const QString &pluginName, const QVector<GuiPlugin> &otherPlugins);
	bool loadPluginData(const GuiPlugin &plugin);
	void unloadSinglePluginData(const GuiPlugin &plugin);
	void loadBrandingAndCards(QVector<GuiPlugin> *plugins);
	void loadPendingBrandingAndCards();
	void applyBranding();
	bool installPluginTranslatorForLanguage(const QString &pluginName, QLocale::Language language);
	QString m_pluginsJson;
	QVector<GuiPlugin> m_plugins;
	QList<Victron::BrandingData> m_branding;
	QList<int> m_brandingFontIds;
	QHash<QString, QHash<QLocale::Language, QTranslator*> > m_pluginTranslators;
	QHash<QString, QPointer<QTranslator> > m_currentTranslators;
	QFileSystemWatcher *m_enabledAppsDirWatcher = nullptr;
	QFileSystemWatcher *m_guiPluginDirsWatcher = nullptr;
	QMap<QString, QStringList> m_pluginDirData;
	QVector<GuiPluginMqttFetcher*> m_mqttFetchers;
	// Over MQTT: each plugin fetched, by name, with the sha256 it was fetched for, so that only
	// a new or changed plugin is fetched again. A disabled plugin is kept too.
	struct MqttPlugin {
		QString sha256;
		QString path;
		QString json;
	};
	QHash<QString, MqttPlugin> m_mqttPlugins;
	// Initialises the plugins from those fetched over MQTT that are enabled.
	void initMqttPlugins(const QStringList &enabled);
	// venus-app-manager's service, and the apps that it publishes under its /GxApps. Only the
	// plugins of an app that it lists, and has enabled, are loaded, apart from those of the
	// example and test apps.
	QPointer<VeQItem> m_appManagerItem;
	QPointer<VeQItem> m_gxAppsItem;
	// The app IDs of the plugins in m_pluginsJson, apart from the example and test apps,
	// including those of the apps that are not enabled.
	QSet<QString> m_pluginAppIds;
	// The app IDs in m_pluginAppIds whose apps were enabled when the plugins were last loaded.
	QSet<QString> m_loadedAppIds;
	// The plugins are first loaded once the apps that are in use are known, so that the plugins of
	// an app in use are not left out at start-up. If venus-app-manager has not published its apps
	// when m_appsTimeoutTimer, which starts when the backend first becomes ready, times out, the
	// plugins are loaded anyway.
	bool m_backendWasReady = false;
	bool m_waitForAppManager = false;
	bool m_appsKnown = false;
	bool m_populatePending = false;
	QTimer m_appsTimeoutTimer;
	QTimer m_appsChangedTimer;
	QTimer m_invokeOnceTimer;
	QTimer m_timeoutTimer;
	bool m_busy = true;
	bool m_brandingAndCardsPending = false;
	QPointer<QQmlEngine> m_qmlEngine;
};

/*
Each plugin can specify one or more integrations.

Each integration is associated with a plugin,
which is identified by the pluginName property.

There are currently 6 supported types of integrations:
	1) a plugin settings page
		- adds an "App settings" entry, which opens the custom
		  settings page, to the page of the plugin's app in
		  Settings/Integrations/Apps.
	2) a device list settings page
		- causes a new navigation list item to be injected into
		  the device list settings page associated with any
		  device whose productId matches the specified productId.
	3) a navigation page
		- causes a new icon to be added to the navigation bar
		  at a named location (default: BeforeNotifications), and an
		  associated page to be added to the swipe view.
	4) a quick access pane
		- causes a new icon to be added to the status bar,
		  which opens an associated custom quick access pane
		  when pressed.
	5) a quick access pane card
		- causes a new card to be injected into one of the
		  existing quick action pane views (i.e. either a
		  controls card, or a switches card).
	6) custom branding
		- the url is a Branding.qml file (Victron.Branding module)
		  whose colors, fonts and splash logos override the
		  built-in ones. The loader reads it once and destroys it.
		  Only the first custom branding plugin in load order is enabled.
		  A later plugin that has a custom branding integration is not enabled.
		  A plugin that also has another integration is not enabled.

** TODO: actually support 4. **
Types 1, 2, 3 (navigation page), 5 (quick access pane card) and 6 (custom branding) are supported.
Type 4 (quick access pane) is not.
*/
class GuiPluginIntegration
{
	Q_GADGET

	// valid for all integrations:
	Q_PROPERTY(QString pluginName READ pluginName)
	Q_PROPERTY(GuiPluginLoader::IntegrationType type READ type)
	Q_PROPERTY(QUrl url READ url)

	// valid for navigation page and quick access pane integrations
	Q_PROPERTY(QUrl icon READ icon)
	Q_PROPERTY(QUrl iconActive READ iconActive)

	// valid for device list settings page integrations only
	Q_PROPERTY(QString title READ title)
	Q_PROPERTY(QString productId READ productId)

	// valid for quick access pane card integrations only
	Q_PROPERTY(GuiPluginLoader::QuickAccessPaneCardType cardType READ cardType)

	// valid for navigation page integrations only
	Q_PROPERTY(GuiPluginLoader::NavigationPageLocation location READ location)

public:
	QString pluginName() const { return m_pluginName; }
	QString title() const { return m_title; }
	QString productId() const { return m_productId; }
	QUrl icon() const { return m_icon; }
	QUrl iconActive() const { return m_iconActive; }
	QUrl url() const { return m_url; }
	GuiPluginLoader::IntegrationType type() const { return m_type; }
	GuiPluginLoader::QuickAccessPaneCardType cardType() const { return m_cardType; }
	GuiPluginLoader::NavigationPageLocation location() const { return m_location; }

	GuiPluginIntegration() = default;
	GuiPluginIntegration(
			const QString &pluginName,
			GuiPluginLoader::IntegrationType type,
			const QUrl &url,
			const QString &productId,
			const QString &title,
			const QUrl &icon,
			GuiPluginLoader::QuickAccessPaneCardType cardType);

private:
	friend class GuiPluginLoader;
	QString m_pluginName;
	QString m_title;
	QString m_productId;
	QUrl m_icon;
	QUrl m_iconActive;
	QUrl m_url;
	GuiPluginLoader::IntegrationType m_type = GuiPluginLoader::InvalidIntegrationType;
	GuiPluginLoader::QuickAccessPaneCardType m_cardType = GuiPluginLoader::InvalidCardType;
	GuiPluginLoader::NavigationPageLocation m_location = GuiPluginLoader::InvalidNavigationPageLocation;
};

/*
Each plugin is specified as a .json blob
which is generated by the gui-v2-plugin-compiler.py script.
Each plugin can include one or more integrations.
*/
class GuiPlugin
{
	Q_GADGET
	Q_PROPERTY(QString name READ name)
	Q_PROPERTY(QString version READ version)
	Q_PROPERTY(QString minRequiredVersion READ minRequiredVersion)
	Q_PROPERTY(QString maxRequiredVersion READ maxRequiredVersion)
	Q_PROPERTY(QString resource READ resource)
	Q_PROPERTY(QVector<QUrl> translations READ translations)
	Q_PROPERTY(QVector<GuiPluginIntegration> integrations READ integrations)
	Q_PROPERTY(QColor color READ color)

public:
	QString name() const { return m_name; }
	QString version() const { return m_version; }
	QString minRequiredVersion() const { return m_minRequiredVersion; }
	QString maxRequiredVersion() const { return m_maxRequiredVersion; }
	QString resource() const { return QString::fromUtf8(m_resource.toBase64()); }
	QVector<QUrl> translations() const { return m_translations; }
	QVector<GuiPluginIntegration> integrations() const { return m_integrations; }
	QColor color() const { return m_color; }

private:
	friend class GuiPluginLoader;
	QString m_name;
	QString m_version;
	QString m_minRequiredVersion;
	QString m_maxRequiredVersion;
	QColor m_color;
	QByteArray m_resource;
	QVector<QUrl> m_translations;
	QVector<GuiPluginIntegration> m_integrations;
	// A hash of the plugin's JSON other than its resource. With the resource, it tells whether a
	// plugin of the same name has changed.
	QByteArray m_sourceHash;
};

class GuiPluginIntegrationModel : public QAbstractListModel, public QQmlParserStatus
{
	Q_OBJECT
	QML_ELEMENT
	Q_INTERFACES(QQmlParserStatus)

	Q_PROPERTY(int count READ count NOTIFY countChanged)

	// filtering
	Q_PROPERTY(GuiPluginLoader::IntegrationType type READ type WRITE setType NOTIFY typeChanged)
	Q_PROPERTY(QString productId READ productId WRITE setProductId NOTIFY productIdChanged)
	Q_PROPERTY(GuiPluginLoader::QuickAccessPaneCardType cardType READ cardType WRITE setCardType NOTIFY cardTypeChanged)

public:
	enum RoleNames {
		IntegrationRole = Qt::UserRole,
		PluginNameRole,
		PluginColorRole,
		TitleRole,
		ProductIdRole,
		IconRole,
		IconActiveRole,
		UrlRole,
		TypeRole,
		CardTypeRole,
		LocationRole,
		// Same string as the title role. The delegate cannot receive the title
		// role, because it already has a title property, which holds the nav bar text.
		SourceTitleRole
	};

	explicit GuiPluginIntegrationModel(QObject *parent = nullptr);

	int rowCount(const QModelIndex &parent) const override;
	QVariant data(const QModelIndex& index, int role) const override;

	int count() const;
	Q_INVOKABLE GuiPluginIntegration integrationAt(int index) const;

	GuiPluginLoader::IntegrationType type() const;
	void setType(GuiPluginLoader::IntegrationType t);
	QString productId() const;
	void setProductId(const QString &productId);
	GuiPluginLoader::QuickAccessPaneCardType cardType() const;
	void setCardType(GuiPluginLoader::QuickAccessPaneCardType ct);

Q_SIGNALS:
	void countChanged();
	void typeChanged();
	void productIdChanged();
	void cardTypeChanged();

protected:
	QHash<int, QByteArray> roleNames() const override;

	// QQmlParserStatus
	void classBegin() override;
	void componentComplete() override;

private:
	void updateIntegrations();
	QVector<GuiPluginIntegration> m_integrations;
	QString m_productId;
	GuiPluginLoader::IntegrationType m_type = GuiPluginLoader::InvalidIntegrationType;
	GuiPluginLoader::QuickAccessPaneCardType m_cardType = GuiPluginLoader::InvalidCardType;
	bool m_complete = false;
};

// Helper class, not part of the public API.
class GuiPluginMqttFetcher : public QObject
{
	Q_OBJECT

public:
	GuiPluginMqttFetcher(const QString &name, const QString &sha256, VeQItem *pluginBaseItem, VeQItem *pluginInfoItem, QObject *parent = nullptr);

	void start();

	QString name()    const { return m_name; }
	bool finished()   const { return m_finished; }
	QByteArray data() const { return m_data; }
	QString sha256()  const { return m_sha256; }
	int chunkCount()  const { return m_chunkCount; }

	QString pluginPath() const { return m_pluginBaseItem ? m_pluginBaseItem->uniqueId() : QString(); }

Q_SIGNALS:
	void failed();
	void succeeded();

private:
	void chunkValueChanged(VeQItem *chunkItem, int chunkNbr, const QVariant &value);
	void checkFinished();
	void timeout();

	// All VeQItem instances are owned by the VeMqttItemProducer, NOT this class.
	VeQItem *m_pluginBaseItem = nullptr;
	VeQItem *m_pluginInfoItem = nullptr;
	QMap<int, QPair<QPointer<VeQItem>, QByteArray> > m_chunkItems;

	QTimer m_timeout;
	QString m_name;
	QString m_sha256;
	QByteArray m_data;
	int m_chunkCount = 0;
	bool m_finished = false;
};

} /* VenusOS */
} /* Victron */

Q_DECLARE_METATYPE(Victron::VenusOS::GuiPluginIntegration)
Q_DECLARE_METATYPE(Victron::VenusOS::GuiPlugin)

#endif // VICTRON_GUIV2_GUIPLUGINS_H

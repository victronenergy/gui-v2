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
class InstallerData;

// Values copied from one Installer plugin. GuiPluginLoader creates this. A plugin file does not.
class InstallerData : public QObject
{
	Q_OBJECT
	QML_ELEMENT
	QML_UNCREATABLE("GuiPluginLoader creates this")

	Q_PROPERTY(bool active READ active NOTIFY changed)
	Q_PROPERTY(QUrl icon READ icon NOTIFY changed)
	Q_PROPERTY(QUrl wordmark READ wordmark NOTIFY changed)
	Q_PROPERTY(QUrl logo READ logo NOTIFY changed)
	Q_PROPERTY(QString title READ title NOTIFY changed)
	Q_PROPERTY(QString contactName READ contactName NOTIFY changed)
	Q_PROPERTY(QString phone READ phone NOTIFY changed)
	Q_PROPERTY(QString email READ email NOTIFY changed)
	Q_PROPERTY(QString website READ website NOTIFY changed)

public:
	explicit InstallerData(QObject *parent = nullptr);

	bool active() const { return m_active; }
	QUrl icon() const { return m_icon; }
	QUrl wordmark() const { return m_wordmark; }
	QUrl logo() const { return m_logo; }
	QString title() const { return m_title; }
	QString contactName() const { return m_contactName; }
	QString phone() const { return m_phone; }
	QString email() const { return m_email; }
	QString website() const { return m_website; }

	void clear();
	void setValues(const QUrl &icon, const QUrl &wordmark, const QUrl &logo,
			const QString &title, const QString &contactName, const QString &phone,
			const QString &email, const QString &website);

Q_SIGNALS:
	void changed();

private:
	bool m_active = false;
	QUrl m_icon;
	QUrl m_wordmark;
	QUrl m_logo;
	QString m_title;
	QString m_contactName;
	QString m_phone;
	QString m_email;
	QString m_website;
};

// needs to be initialised before loading the UI.
class GuiPluginLoader : public QObject
{
	Q_OBJECT
	QML_ELEMENT
	QML_SINGLETON

	Q_PROPERTY(bool busy READ busy NOTIFY busyChanged)
	Q_PROPERTY(QString pluginsJson READ pluginsJson WRITE setPluginsJson NOTIFY pluginsJsonChanged)
	Q_PROPERTY(QVector<GuiPlugin> plugins READ plugins NOTIFY pluginsChanged)
	Q_PROPERTY(InstallerData* installer READ installer CONSTANT)

public:
	enum IntegrationType {
		InvalidIntegrationType,
		PluginSettingsPage,
		DeviceListSettingsPage,
		NavigationPage,
		QuickAccessPane,
		QuickAccessPaneCard,
		Branding,
		Installer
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
	InstallerData *installer() const { return m_installer; }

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
	// the name is valid, or the reason it is not. A valid name starts with a
	// letter, then contains only letters, digits and underscores, and is at
	// most 64 characters. The plugin compiler uses the same rule.
	static QString checkPluginName(const QString &name);

	// Reads plugin entries from a compiled-plugins JSON array. Skips an entry
	// that cannot be used, including one whose name is not valid, and one that
	// has a Branding or Installer integration together with another integration.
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

	// Enables the first Installer plugin in *plugins (load order). A later plugin that has an
	// Installer integration is removed and returned, so the caller can unload it. Copies that
	// plugin's values into *installer. A file that cannot be loaded, or that is missing
	// icon, logo or title, does not count as enabled, so a later Installer plugin can
	// still be enabled. A second Installer integration on the accepted plugin is not read.
	static QVector<GuiPlugin> enableFirstInstallerPlugin(
			QQmlEngine *engine,
			QVector<GuiPlugin> *plugins,
			InstallerData *installer);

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
	// Returns an empty string if this build's Victron.Branding is new
	// enough, or the reason it is not. A missing value means no requirement.
	// The value must be a "major.minor" string, with the same major as the
	// Victron.Branding module and a minor that is not newer.
	static QString checkRequiredBrandingVersion(const QJsonValue &value);

	// Returns the valid integrations of the plugin. If
	// checkRequiredGuiPluginsVersion() rejects requiredGuiPluginsVersion,
	// the integrations are left out. If checkRequiredBrandingVersion()
	// rejects requiredBrandingVersion, the Branding and Installer
	// integrations are left out.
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
	void watchPluginDirs(const QString &appsDir);
	void readFromFilesystem(const QString &path);
	void initPlugins();
	void populatePlugins();
	static QColor determineColor(const QString &pluginName, const QVector<GuiPlugin> &otherPlugins);
	bool loadPluginData(const GuiPlugin &plugin);
	void unloadPluginData(bool clearCache);
	void unloadSinglePluginData(const GuiPlugin &plugin);
	void loadBrandingAndCards(QVector<GuiPlugin> *plugins);
	void loadPendingBrandingAndCards();
	static bool readInstaller(QQmlEngine *engine, const QUrl &url, const QString &pluginName,
			InstallerData *installer);
	void applyBranding();
	bool installPluginTranslatorForLanguage(const QString &pluginName, QLocale::Language language);
	QString m_pluginsJson;
	QVector<GuiPlugin> m_plugins;
	QList<Victron::BrandingData> m_branding;
	InstallerData *m_installer = nullptr;
	QList<int> m_brandingFontIds;
	QHash<QString, QHash<QLocale::Language, QTranslator*> > m_pluginTranslators;
	QHash<QString, QPointer<QTranslator> > m_currentTranslators;
	QFileSystemWatcher *m_enabledAppsDirWatcher = nullptr;
	QFileSystemWatcher *m_guiPluginDirsWatcher = nullptr;
	QMap<QString, QStringList> m_pluginDirData;
	QVector<GuiPluginMqttFetcher*> m_mqttFetchers;
	QTimer m_invokeOnceTimer;
	QTimer m_timeoutTimer;
	bool m_busy = true;
	bool m_brandingAndCardsPending = false;
	QPointer<QQmlEngine> m_qmlEngine;
};

/*
Each plugin can specify one or more integrations. Each integration belongs to the plugin named by
pluginName.

The integration types are the IntegrationType values:
	PluginSettingsPage: the plugin entry in Settings/Integrations/UI Plugins opens this page.
	DeviceListSettingsPage: a list item on the settings page of a device with this productId.
	NavigationPage: an icon in the navigation bar, at a named location, and a page in the swipe view.
	QuickAccessPane: an icon in the status bar that opens a quick access pane.
	QuickAccessPaneCard: a card in the Controls pane or the Switches pane.
	Branding: a Branding.qml file. The loader reads it once and destroys it. Only the first one is enabled.
	Installer: an Installer file. The loader copies its values and destroys it. Only the first valid one is used.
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
};

class GuiPluginModel : public QAbstractListModel, public QQmlParserStatus
{
	Q_OBJECT
	QML_ELEMENT
	Q_INTERFACES(QQmlParserStatus)

	Q_PROPERTY(int count READ count NOTIFY countChanged)

public:
	enum RoleNames {
		PluginRole = Qt::UserRole,
		NameRole,
		VersionRole,
		MinRequiredVersionRole,
		MaxRequiredVersionRole,
		ColorRole,
		ResourceRole,
		TranslationsRole,
		IntegrationsRole
	};

	explicit GuiPluginModel(QObject *parent = nullptr);

	int rowCount(const QModelIndex &parent) const override;
	QVariant data(const QModelIndex& index, int role) const override;

	int count() const;
	Q_INVOKABLE GuiPlugin pluginAt(int index) const;

Q_SIGNALS:
	void countChanged();

protected:
	QHash<int, QByteArray> roleNames() const override;

	// QQmlParserStatus
	void classBegin() override;
	void componentComplete() override;

private:
	void updatePlugins();
	QVector<GuiPlugin> m_plugins;
	bool m_complete = false;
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

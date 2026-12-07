/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include <QDir>

#include "src/language.h"
#include "src/logging.h"
#include "src/backendconnection.h"
#include "src/uiconfig.h"
#include "src/guiplugins.h"
#include "src/allservicesmodel.h"
#include "src/mockmanager.h"
#include "src/uitest.h"
#include "src/uitestutils.h"
#include "src/frameratemodel.h"
#include "src/screenblanker.h"
#include "src/urlinterceptor.h"
#include "src/tintedimageprovider.h"

#if defined(VENUS_WEBASSEMBLY_BUILD)
#include <emscripten/html5.h>
#include <emscripten/val.h>
#include <emscripten.h>
#include <QUrl>
#include <QUrlQuery>
#endif

#include <QGuiApplication>
#include <QQuickView>
#include <QSurfaceFormat>
#include <QQmlComponent>
#include <QQmlEngine>
#include <QQuickWindow>
#include <QCommandLineParser>
#include <QQuickItem>
#include <QSize>
#include <QStyleHints>

#include <QtDebug>

#include "themeobjects.h"
#include "QZXing.h"

namespace {

int forcedWindowWidth = 0;
int forcedWindowHeight = 0;

#if defined(VENUS_WEBASSEMBLY_BUILD)
EM_BOOL visibilitychange_callback(int /* eventType */, const EmscriptenVisibilityChangeEvent *e, void *userData)
{
	Victron::VenusOS::UiConfig *uiconfig = static_cast<Victron::VenusOS::UiConfig*>(userData);
	uiconfig->setApplicationVisible(!e->hidden);
	return 0;
}
#endif // VENUS_WEBASSEMBLY_BUILD

QString calculateMqttAddressFromShard(const QString &shard)
{
	return QStringLiteral("wss://webmqtt%1.victronenergy.com/mqtt").arg(shard);
}

QString calculateMqttAddressFromPortalId(const QString &portalId)
{
	int shard = 0;
	const QString lower = portalId.toLower().trimmed();
	for (const QChar &ch : lower) {
		shard += ch.toLatin1();
	}
	const QString shardStr = shard > 0 ? QStringLiteral("%1").arg(shard % 128) : QString();
	return calculateMqttAddressFromShard(shardStr);
}

void applyForcedResolution(const QString &resolutionValue)
{
	int width = 0;
	int height = 0;
	QString error;
	if (!Victron::VenusOS::UiTestUtils::parseResolution(resolutionValue, &width, &height, &error)) {
		qFatal("Invalid --resolution '%s': %s", qPrintable(resolutionValue), qPrintable(error));
	}
#if defined(VENUS_WEBASSEMBLY_BUILD)
	qWarning() << "--resolution is ignored on WebAssembly";
#elif !defined(VENUS_DESKTOP_BUILD)
	qWarning() << "--resolution is only supported in desktop builds";
#else
	// Theme.screenSize is read by loadTargetPageNavigation() to select
	// *_Portrait vs *_Landscape routes, and by Main.qml layout Loaders.
	// Apply it here, before those run. Do not change this later: mid-run
	// resize/reorientation is not supported.
	Victron::VenusOS::ThemeSingleton *theme = Victron::VenusOS::ThemeSingleton::create();
	constexpr int sevenInchMinimumWidth = 1024;
	if (width < height) {
		theme->setScreenSize(Victron::VenusOS::Theme::Portrait);
	} else if (width >= sevenInchMinimumWidth) {
		theme->setScreenSize(Victron::VenusOS::Theme::SevenInch);
	} else {
		theme->setScreenSize(Victron::VenusOS::Theme::FiveInch);
	}
	theme->setGeometry_screen_width(width);
	theme->setGeometry_screen_height(height);
	forcedWindowWidth = width;
	forcedWindowHeight = height;
	const char *screenSizeName = theme->screenSize() == Victron::VenusOS::Theme::Portrait
			? "Portrait"
			: theme->screenSize() == Victron::VenusOS::Theme::SevenInch
				? "SevenInch"
				: "FiveInch";
	qInfo().nospace() << "Using --resolution " << width << "x" << height
			<< " (Theme.screenSize=" << screenSizeName << ")";
#endif
}

void initBackend(bool *enableFpsCounter, bool *skipSplashScreen)
{
	Victron::VenusOS::UiConfig *uiconfig = Victron::VenusOS::UiConfig::create();

	QString queryMqttAddress, queryMqttPortalId, queryMqttShard, queryMqttUser, queryMqttPass, queryMqttToken, queryFpsCounter, queryColorScheme, queryAnimation, queryNodeRedUrl, querySignalKUrl;
#if defined(VENUS_WEBASSEMBLY_BUILD)
	emscripten_set_visibilitychange_callback(static_cast<void*>(uiconfig), 1, visibilitychange_callback);
	emscripten::val webLocation = emscripten::val::global("location");
	const QUrl webLocationUrl = QUrl(QString::fromStdString(webLocation["href"].as<std::string>()));
	const QUrlQuery query(webLocationUrl);
	if (query.hasQueryItem("mqtt")) {
		queryMqttAddress = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("mqtt").toUtf8())); // e.g.: "ws://192.168.5.96:9001/"
	}
	if (query.hasQueryItem("id")) {
		queryMqttPortalId = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("id").toUtf8())); // e.g.: some cerbogx portal id.
	}
	if (query.hasQueryItem("shard")) {
		queryMqttShard = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("shard").toUtf8())); // e.g.: "114" (or "vrm" for API)
	}
	if (query.hasQueryItem("user")) {
		queryMqttUser = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("user").toUtf8())); // e.g.: vrmlogin_live_user.name@example.com
	}
	if (query.hasQueryItem("pass")) {
		queryMqttPass = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("pass").toUtf8())); // e.g.: some password
	}
	if (query.hasQueryItem("token")) {
		queryMqttToken = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("token").toUtf8())); // e.g.: some JWT token from VRM.
	}
	if (query.hasQueryItem("fpsCounter")) {
		queryFpsCounter = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("fpsCounter").toUtf8())); // e.g.: enabled
	}
	if (query.hasQueryItem("nodeRedUrl")) {
		queryNodeRedUrl = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("nodeRedUrl").toUtf8())); // e.g.: "https://192.168.1.132:1881/"
	}
	if (query.hasQueryItem("signalKUrl")) {
		querySignalKUrl = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("signalKUrl").toUtf8())); // e.g.: "http://192.168.1.132:3000/"
	}
	if (query.hasQueryItem("colorScheme")) {
		// "dark" forces dark mode, "light" forces light mode, "auto" forces auto mode, "default" uses the user choice
		queryColorScheme = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("colorScheme").toUtf8())); // e.g.: "dark", "light", "auto", "default"
	}
	if (query.hasQueryItem("animation")) {
		queryAnimation = QString::fromUtf8(QByteArray::fromPercentEncoding(query.queryItemValue("animation").toUtf8())); // e.g.: "true", "false"; omitted means true
	}
#endif

	QCommandLineParser parser;
	parser.setApplicationDescription("Venus GUI");
	parser.addHelpOption();
	parser.addVersionOption();

	QList<QCommandLineOption> optionList;

	QCommandLineOption dbusAddress({ "d", "dbus" },
		QGuiApplication::tr("Use D-Bus data source: connect to the specified D-Bus address."),
		QGuiApplication::tr("address", "D-Bus address"));
	parser.addOption(dbusAddress);
	optionList << dbusAddress;

	QCommandLineOption dbusDefault("dbus-default",
		QGuiApplication::tr("Use D-Bus data source: connect to the default D-Bus address"));
	parser.addOption(dbusDefault);
	optionList << dbusDefault;

	// If the MQTT Address is provided, then it's a local LAN MQTT broker (e.g. the CerboGX address).
	QCommandLineOption mqttAddress({ "m", "mqtt" },
		QGuiApplication::tr("Use MQTT data source: connect to the specified MQTT broker address."),
		QGuiApplication::tr("address", "MQTT broker address"));
	parser.addOption(mqttAddress);
	optionList << mqttAddress;

	// Otherwise, we need to calculate the VRM broker shard address from the portal id.
	QCommandLineOption mqttPortalId({ "i", "id" },
		QGuiApplication::tr("MQTT data source device portal id."),
		QGuiApplication::tr("portalId"));
	parser.addOption(mqttPortalId);
	optionList << mqttPortalId;

	QCommandLineOption mqttShard({ "s", "shard" },
		QGuiApplication::tr("MQTT VRM webhost shard"),
		QGuiApplication::tr("shard", "MQTT VRM webhost shard"));
	parser.addOption(mqttShard);
	optionList << mqttShard;

	QCommandLineOption mqttUser({ "u", "user" },
		QGuiApplication::tr("MQTT data source username"),
		QGuiApplication::tr("user", "MQTT broker username."));
	parser.addOption(mqttUser);
	optionList << mqttUser;

	QCommandLineOption mqttPass({ "p", "pass" },
		QGuiApplication::tr("MQTT data source password"),
		QGuiApplication::tr("pass", "MQTT broker password."));
	parser.addOption(mqttPass);
	optionList << mqttPass;

	QCommandLineOption mqttToken({ "t", "token" },
		QGuiApplication::tr("MQTT data source token"),
		QGuiApplication::tr("token", "MQTT broker auth token."));
	parser.addOption(mqttToken);
	optionList << mqttToken;

	QCommandLineOption fpsCounter({ "f", "fpsCounter" },
		QGuiApplication::tr("Enable FPS counter"));
	parser.addOption(fpsCounter);
	optionList << fpsCounter;

	QCommandLineOption skipSplash("skip-splash",
		QGuiApplication::tr("Skip splash screen"));
	parser.addOption(skipSplash);
	optionList << skipSplash;

	QCommandLineOption mockMode({ "k", "mock" },
		QGuiApplication::tr("Use mock data source for testing."));
	parser.addOption(mockMode);
	optionList << mockMode;

	QCommandLineOption mockConfig({ "mc", "mock-conf" },
		QGuiApplication::tr("Name of mock configuration"),
		QGuiApplication::tr("mockConfig", "Configuration name"));
	parser.addOption(mockConfig);
	optionList << mockConfig;

	QCommandLineOption uiTest({ "uit", "ui-test" },
		QGuiApplication::tr("Name of UI test"),
		QGuiApplication::tr("uiTest", "UI test name"));
	parser.addOption(uiTest);
	optionList << uiTest;

	QCommandLineOption uiTestCapture("ui-test-capture",
		QGuiApplication::tr("Save an image of the page given by --ui-test once it is shown"));
	parser.addOption(uiTestCapture);
	optionList << uiTestCapture;

	QCommandLineOption uiTestHeadless("ui-test-headless",
		QGuiApplication::tr("Run the UI test specified by --ui-test without saving or comparing "
			"images, and report the result on stdout/stderr. This provides a quick smoke test of "
			"the UI."));
	parser.addOption(uiTestHeadless);
	optionList << uiTestHeadless;

	QCommandLineOption noMockTimers("no-mock-timers",
		QGuiApplication::tr("Set to disable mock timers on startup"));
	parser.addOption(noMockTimers);
	optionList << noMockTimers;

	QCommandLineOption mockCoverage("mock-coverage",
		QGuiApplication::tr("On a normal exit, print the uids that the UI requested but that are "
							"not provided by the loaded mock configuration. Note that this needs "
							"the application to quit through its event loop, so it prints nothing "
							"if the process is killed with a signal"));
	parser.addOption(mockCoverage);
	optionList << mockCoverage;

	QCommandLineOption nodeRedUrl("nodeRedUrl",
		QGuiApplication::tr("Node-RED URL"),
		QGuiApplication::tr("url", "Node-RED URL"));
	parser.addOption(nodeRedUrl);
	optionList << nodeRedUrl;

	QCommandLineOption signalKUrl("signalKUrl",
		QGuiApplication::tr("Signal K URL"),
		QGuiApplication::tr("url", "Signal K URL"));
	parser.addOption(signalKUrl);
	optionList << signalKUrl;

	QCommandLineOption colorScheme("colorScheme",
		QGuiApplication::tr("Color scheme (dark, light, auto, default)"),
		QGuiApplication::tr("scheme", "Color scheme value"));
	parser.addOption(colorScheme);
	optionList << colorScheme;

	QCommandLineOption animation("animation",
		QGuiApplication::tr("UI animations (true, false). Defaults to true if not supplied."),
		QGuiApplication::tr("true|false", "Animation value"));
	parser.addOption(animation);
	optionList << animation;

	QCommandLineOption resolution("resolution",
		QGuiApplication::tr("Window resolution as WxH, applied before the UI loads."),
		QGuiApplication::tr("WxH", "Window width and height"));
	parser.addOption(resolution);
	optionList << resolution;


	const QStringList args = QCoreApplication::arguments();
	const QStringList normalizedArgs = Victron::VenusOS::UiTestUtils::normalizeUiTestArguments(args);

	// parser.setUnknownOptionMode(QCommandLineParser::IgnoreUnknownOptions); did not work
	// in Qt 6.8.3, so we manually filter the arguments.
	// Build a set of all valid option names (including short and long forms)
	QSet<QString> validOptions;
	for (const QCommandLineOption &opt : optionList) {
		for (const QString &name : opt.names()) {
			// Options can be specified with either a single dash or double dash
			validOptions.insert("-" + name);
			validOptions.insert("--" + name);
		}
	}

	// Filter arguments: skip unknown options and all their values.
	QStringList filteredArgs;
	for (int i = 0; i < normalizedArgs.size(); ++i) {
		const QString &arg = normalizedArgs.at(i);
		if (arg.startsWith('-')) {
			QString optName = arg;
			int eq = optName.indexOf('=');
			if (eq > 0)
				optName = optName.left(eq);
			if (!validOptions.contains(optName)) {
				// Skip this unknown option and all following values until next option or end
				while (i + 1 < normalizedArgs.size() && !normalizedArgs.at(i + 1).startsWith('-'))
					++i;
				continue;
			}
		}
		filteredArgs << arg;
	}

	// If the original command line arguments and the filtered arguments differ,
	// print the original, filtered and removed arguments.
	if (filteredArgs.size() != normalizedArgs.size()) {
		qWarning() << "Unknown command line arguments were filtered out!";
		qInfo() << "|- Original:" << normalizedArgs.join(' ');
		qInfo() << "|- Filtered:" << filteredArgs.join(' ');

		QStringList removed;
		for (const QString &arg : normalizedArgs) {
			if (!filteredArgs.contains(arg)) {
				removed << arg;
			}
		}
		qInfo() << "|- Removed:" << removed.join(' ');
	}

	parser.process(filteredArgs);

	if (parser.isSet(resolution)) {
		applyForcedResolution(parser.value(resolution));
	}

	// Load a UI test configuration if --ui-test is specified.
	Victron::VenusOS::UiTestConfiguration uiTestConf;
	QString uiTestName = parser.value(uiTest);
	if (uiTestName.isEmpty()) {
		uiTestName = Victron::VenusOS::UiTestUtils::parseUiTestValueFromArgs(normalizedArgs);
	}
	if (!uiTestName.isEmpty()) {
		// A UI test may load the example and test plugins, in any build.
		Victron::VenusOS::GuiPluginLoader::setAcceptExampleAndTestAppIds(true);
		if (Victron::VenusOS::UiTestConfiguration::exists(uiTestName)) {
			if (parser.isSet(uiTestCapture)) {
				// Test configurations choose their own captures.
				qFatal() << "Error: --ui-test-capture only works when --ui-test is a page path,"
						 << "not the test configuration" << uiTestName;
			}
			uiTestConf.load(uiTestName);
		} else {
			uiTestConf.loadTargetPageNavigation(uiTestName, parser.isSet(uiTestCapture));
		}
	} else if (parser.isSet(uiTestCapture)) {
		qFatal() << "Error: --ui-test-capture requires --ui-test with a page path";
	}
	if (parser.isSet(uiTestCapture) && parser.isSet(uiTestHeadless)) {
		qFatal() << "Error: --ui-test-capture saves an image, but --ui-test-headless saves none";
	}

	// Load the specified --mock-conf option.
	QString mockConfName = parser.value(mockConfig);

	Victron::VenusOS::BackendConnection *backend = Victron::VenusOS::BackendConnection::create();
	if (parser.isSet(mqttAddress) || parser.isSet(mqttPortalId)) {
		if (parser.isSet(mqttUser)) {
			backend->setUsername(parser.value(mqttUser));
		}
		if (parser.isSet(mqttPass)) {
			backend->setPassword(parser.value(mqttPass));
		}
		if (parser.isSet(mqttToken)) {
			backend->setToken(parser.value(mqttToken));
		}
		if (parser.isSet(mqttPortalId)) {
			backend->setPortalId(parser.value(mqttPortalId));
		}
		if (parser.isSet(mqttShard)) {
			backend->setShard(parser.value(mqttShard));
		}
	}
	if (parser.isSet(mqttAddress)) {
		backend->setType(Victron::VenusOS::BackendConnection::MqttSource, parser.value(mqttAddress));
	} else if (parser.isSet(mqttShard)) {
		const QString shard = parser.value(mqttShard);
		if (shard.compare(QStringLiteral("vrm"), Qt::CaseInsensitive) == 0) {
			// use the VRM API to determine the shard / address
			backend->loginVrmApi();
		} else {
			// append the provided string directly as the shard value
			backend->setType(Victron::VenusOS::BackendConnection::MqttSource, calculateMqttAddressFromShard(shard));
		}
	} else if (parser.isSet(mqttPortalId)) {
		backend->setType(Victron::VenusOS::BackendConnection::MqttSource, calculateMqttAddressFromPortalId(parser.value(mqttPortalId)));
	} else if (parser.isSet(mockMode) || !mockConfName.isEmpty() || !uiTestConf.mockConfiguration().isEmpty()) {
		// Use the mock backend if --mock or --mock-conf are set, or if the --ui-test option
		// requires the mock backend.
		backend->setType(Victron::VenusOS::BackendConnection::MockSource);
	} else {
#if defined(VENUS_WEBASSEMBLY_BUILD)
		backend->setUsername(queryMqttUser);
		backend->setPassword(queryMqttPass);
		backend->setToken(queryMqttToken);
		backend->setPortalId(queryMqttPortalId);
		backend->setShard(queryMqttShard);
		if (!queryMqttShard.isEmpty()) {
			if (queryMqttShard.compare(QStringLiteral("vrm"), Qt::CaseInsensitive) == 0) {
				// use the VRM API to determine the shard / address
				backend->loginVrmApi();
			} else {
				// append the provided string directly as the shard value
				backend->setType(Victron::VenusOS::BackendConnection::MqttSource, calculateMqttAddressFromShard(queryMqttShard));
			}
		} else if (!queryMqttPortalId.isEmpty()) {
			backend->setType(Victron::VenusOS::BackendConnection::MqttSource, calculateMqttAddressFromPortalId(queryMqttPortalId));
		} else {
			backend->setType(Victron::VenusOS::BackendConnection::MqttSource, queryMqttAddress);
		}
#else
		const QString address = parser.isSet(dbusDefault) ? QStringLiteral("tcp:host=localhost,port=3000") : parser.value(dbusAddress);
		backend->setType(Victron::VenusOS::BackendConnection::DBusSource, address);
#endif
	}

	// Set up the mock backend before loading the UI test configuration. A test may override the
	// mock configuration, the mock timers (off unless it asks for them) and
	// /Settings/Gui2/UIAnimations, which needs the mock values to be loaded first.
	if (backend->type() == Victron::VenusOS::BackendConnection::MockSource) {
		Victron::VenusOS::MockManager *mockManager = Victron::VenusOS::MockManager::create();
		mockManager->setTimersActive(!parser.isSet(noMockTimers));

		// Some UI tests specify a mock configuration, if the test is only designed to be run
		// against that configuration. In that case, exit with an error if --mock-conf is also set,
		// as that may conflict with the configuration specified by the UI test.
		if (!mockConfName.isEmpty() && !uiTestConf.mockConfiguration().isEmpty()) {
			qFatal() << "Error: --mock-conf was set but --ui-test" << uiTestName
					 << "already specifies a mock configuration:" << uiTestConf.dirName();
		}
		if (mockConfName.isEmpty() && uiTestConf.mockConfiguration().isEmpty()) {
			// Use "maximal" as the default mock configuration, if none is set.
			mockConfName = "maximal";
		}

		// Load the mock configuration. If the UI test specifies one, it is loaded by UiTest
		// instead; loading a configuration here as well would merge the two configurations.
		if (!mockConfName.isEmpty()) {
			const QString confJson = QString(":/data/mock/conf/%1.json").arg(mockConfName);
			mockManager->loadConfiguration(confJson);
		}

		if (parser.isSet(mockCoverage)) {
			QObject::connect(qApp, &QCoreApplication::aboutToQuit,
				mockManager, [mockManager] { mockManager->dumpMissingValues(); });
		}
	}

	// Load the UI test configuration if --ui-test is specified.
	if (uiTestConf.isValid()) {
		Victron::VenusOS::UiTest *uiTest = Victron::VenusOS::UiTest::create();
		uiTest->setHeadless(parser.isSet(uiTestHeadless));
		uiTest->loadConfiguration(uiTestConf);
	} else if (parser.isSet(uiTestHeadless)) {
		qWarning() << "Ignoring --ui-test-headless as no UI test was specified with --ui-test";
	}

	if (parser.isSet(fpsCounter) || queryFpsCounter.contains(QStringLiteral("enable"))) {
		*enableFpsCounter = true;
	}
	if (parser.isSet(skipSplash)) {
		*skipSplashScreen = true;
	}
	if (parser.isSet(nodeRedUrl)) {
		backend->setNodeRedUrl(parser.value(nodeRedUrl));
	} else if (!queryNodeRedUrl.isEmpty()) {
		backend->setNodeRedUrl(queryNodeRedUrl);
	}
	if (parser.isSet(signalKUrl)) {
		backend->setSignalKUrl(parser.value(signalKUrl));
	} else if (!querySignalKUrl.isEmpty()) {
		backend->setSignalKUrl(querySignalKUrl);
	}

	QString colorSchemeValue = QString("default");
	if (parser.isSet(colorScheme)) {
		colorSchemeValue = parser.value(colorScheme).toLower();
	} else if (!queryColorScheme.isEmpty()) {
		colorSchemeValue = queryColorScheme.toLower();
	}

	bool animationEnabled = true;
	if (parser.isSet(animation)) {
		animationEnabled = parser.value(animation).toLower() != QStringLiteral("false");
	} else if (!queryAnimation.isEmpty()) {
		animationEnabled = queryAnimation.toLower() != QStringLiteral("false");
	}
	uiconfig->setAnimationEnabled(animationEnabled);

	Victron::VenusOS::Theme::ForcedColorScheme forcedScheme;
	if (colorSchemeValue == "dark") {
		forcedScheme = Victron::VenusOS::Theme::ForcedColorSchemeDark;
	} else if (colorSchemeValue == "light") {
		forcedScheme = Victron::VenusOS::Theme::ForcedColorSchemeLight;
	} else if (colorSchemeValue == "auto") {
		forcedScheme = Victron::VenusOS::Theme::ForcedColorSchemeAuto;
	} else { // default
		forcedScheme = Victron::VenusOS::Theme::ForcedColorSchemeDefault;
	}
	Victron::VenusOS::ThemeSingleton *theme = Victron::VenusOS::ThemeSingleton::create();
	theme->setForcedColorScheme(forcedScheme);

	// Initialize main models
	Victron::VenusOS::AllServicesModel::create();
}

} // namespace

#if defined(VENUS_WEBASSEMBLY_BUILD)

EM_JS(const char *, getLocationHrefUtf8, (), {
	let locationString = location.href;
	let length = lengthBytesUTF8(locationString) + 1;
	let locationUtf8 = _malloc(length);
	stringToUTF8(locationString, locationUtf8, length);
	return locationUtf8;
});

EM_JS(int, getWindowInnerWidth, (), {
	return window.innerWidth;
});

EM_JS(int, getWindowInnerHeight, (), {
	return window.innerHeight;
});

EM_JS(void, setInputMethodActive, (bool active), {
	// Keep the browser's on-screen keyboard open while a Qt item accepts input.
	//
	// The keyboard is open exactly while Qt's hidden IME <input> element (created
	// by QWasmInputContext, recognizable by its 'data-qinputcontext' JS property)
	// holds DOM focus. Qt calls preventDefault() on all pointer events, which is
	// supposed to suppress the browser's synthesized compatibility mouse events,
	// but older mobile WebViews (e.g. Raymarine/Garmin MFDs) still fire them after
	// touchend - or run context-menu handling after a long press - which blurs
	// the IME input onto <body> and closes the keyboard right after it opened.
	// See https://github.com/victronenergy/venus-html5-app/issues/558
	//
	// Two defenses, both armed only while a Qt item accepting input method has
	// active focus:
	//
	// 1. Cancel touchend to suppress the compatibility machinery at the source
	//    (the classic "FastClick" technique, implemented by exactly these old
	//    WebViews). Qt is unaffected: it consumes pointerup, which fires before
	//    touchend, and never uses the compatibility mouse events.
	//
	// 2. As a safety net for steal paths not covered by 1, restore focus when
	//    the IME input blurs and shortly after nothing but <body> holds focus.
	//    Qt's intentional keyboard dismissal is unaffected: it deactivates the
	//    field first (disarming this guard, synchronously before any queued
	//    callback runs) and refocuses its canvas rather than <body>.
	Module.qtInputMethodActive = active;
	if (Module.qtImeFocusGuardInstalled)
		return;
	Module.qtImeFocusGuardInstalled = true;
	document.addEventListener("touchend", function(e) {
		if (!Module.qtInputMethodActive)
			return;
		// Only cancel touches on Qt-owned elements: the container elements the
		// embedder passed to qtLoad() (Qt renders in a shadow DOM inside them,
		// so event retargeting makes the container itself the target of touches
		// on the Qt UI) and the light-DOM IME input. Leaves any surrounding DOM
		// of the embedding page (e.g. VRM) untouched while the keyboard is open.
		var target = e.target;
		var qtOwned = target["data-qinputcontext"] !== undefined
			|| (Module.qtContainerElements || []).some(function(container) {
				return container === target || container.contains(target);
			});
		if (qtOwned)
			e.preventDefault();
	}, { passive: false, capture: true });
	document.addEventListener("focusout", function(e) {
		var input = e.target;
		if (!input || input["data-qinputcontext"] === undefined)
			return;
		// One frame is enough for an intentional focus move to land on its new
		// target; exact timing is not critical, as the guard re-arms on every
		// focusout of the IME input, so even a steal arriving later (e.g. a
		// delayed compatibility click) re-triggers it.
		if (Module.qtImeRestoreRaf !== undefined)
			cancelAnimationFrame(Module.qtImeRestoreRaf);
		Module.qtImeRestoreRaf = requestAnimationFrame(function() {
			Module.qtImeRestoreRaf = undefined;
			if (Module.qtInputMethodActive
					&& document.activeElement === document.body
					&& input.isConnected) {
				input.focus({ preventScroll: true });
			}
		});
	}, true);
});

EM_JS(bool, hasNativeVirtualKeyboard, (), {
	// Not the best way to test for whether gui-v2 is running in a mobile browser that has its own
	// VKB, but once QTBUG-128406 is fixed, the wasm keyboard handler can be removed.
	return /Android|iPad|iPhone/i.test(navigator.userAgent)
		   // Newer iPads use a Macintosh user agent, so need a hacky test here.
		|| (/Macintosh/i.test(navigator.userAgent) && navigator.maxTouchPoints && navigator.maxTouchPoints > 1);
});

EM_JS(void, wasmPerfMark, (const char *name), {
	// window.wasmDebugEnabled is set by wasm/index.html once the HEAD
	// /debug check resolves, before qtLoad() (and therefore main()) runs.
	if (!window.wasmDebugEnabled) return;
	const label = UTF8ToString(name);
	try { performance.mark(label); } catch (e) {}
	console.log("[WASM Perf] " + label + " [t=" + performance.now().toFixed(1) + "ms]");
});

#endif

// Log a named startup phase to the browser console and DevTools performance
// timeline, in the same format as the [WASM Perf] entries in wasm/index.html.
// No-op on non-WASM builds.
static inline void perfMark(const char *phase)
{
#if defined(VENUS_WEBASSEMBLY_BUILD)
	wasmPerfMark(phase);
#else
	Q_UNUSED(phase);
#endif
}

int main(int argc, char *argv[])
{
#if defined(VENUS_WEBASSEMBLY_BUILD)
	// Timestamp Qt log lines so browser console output can be correlated with
	// the [WASM Perf] entries logged by wasm/index.html.
	qSetMessagePattern(QStringLiteral("[%{time process}] %{if-category}%{category}: %{endif}%{message}"));
#endif
	perfMark("main() entered");
	qInfo().nospace() << "Victron gui version: v" << PROJECT_VERSION_MAJOR << "." << PROJECT_VERSION_MINOR << "." << PROJECT_VERSION_PATCH;

	// Must set the default QSurfaceFormat before creating the app object.
	QSurfaceFormat surfaceFormat;
	surfaceFormat.setDepthBufferSize(24);
	surfaceFormat.setStencilBufferSize(8);
#if defined(VENUS_GX_BUILD_ARM) || defined(VENUS_WEBASSEMBLY_BUILD)
	// CerboGX and WASM don't support multisample render buffers; other platforms do.
	surfaceFormat.setSamples(-1);
	Victron::VenusOS::UiConfig::create()->setMsaaEnabled(false);
#else
	surfaceFormat.setSamples(4);
#endif
	QSurfaceFormat::setDefaultFormat(surfaceFormat);
#if defined(VENUS_GX_BUILD_AARCH64)
	// Shader disk cache doesn't work properly on new hardware.
	QCoreApplication::setAttribute(Qt::AA_DisableShaderDiskCache);
#endif

#if !defined(VENUS_WEBASSEMBLY_BUILD) && !defined(VENUS_DESKTOP_BUILD)
	// The qt vkb behaves in an annoying manner in qt6.5.2 wasm builds (but not other versions).
	// It pops up every time you tap the screen, making landscape mode unusable.
	// The native vkb gets used instead, so a keyboard is still available when required.
	qputenv("QT_IM_MODULE", QByteArray("qtvirtualkeyboard"));
#endif

	qreal scaleFactor = 1.0;

#if defined(VENUS_WEBASSEMBLY_BUILD)
	// Take both portrait and landscape into account since the
	// user can rotate the screen while the app is running
	qreal width = qMax(getWindowInnerWidth(), getWindowInnerHeight());
	qreal height = qMin(getWindowInnerWidth(), getWindowInnerHeight());

	if (width > 0 && height > 0) {
		Victron::VenusOS::ThemeSingleton *theme = Victron::VenusOS::ThemeSingleton::create();
		scaleFactor = qMax(1.0, qMin(width/theme->geometry_screen_width(), height/theme->geometry_screen_height()));
	}

	Victron::VenusOS::UiConfig::create()->setNeedsWasmKeyboardHandler(hasNativeVirtualKeyboard());
#endif

	std::string scaleAsString = std::to_string(scaleFactor);
	QByteArray scaleAsQByteArray(scaleAsString.c_str(), scaleAsString.length());
	qputenv("QT_SCALE_FACTOR", scaleAsQByteArray);

	QGuiApplication app(argc, argv);
	perfMark("QGuiApplication created");
	QGuiApplication::setApplicationName("Venus");
	QGuiApplication::setApplicationVersion("2.0");

	QGuiApplication::styleHints()->setWheelScrollLines(5);

	bool enableFpsCounter = false;
	bool skipSplashScreen = false;

	QQmlEngine engine;
	// If QML files are installed alongside the executable, load them from the
	// filesystem instead of from compiled-in resources. This is always the case
	// for GX builds, and also for desktop builds installed with an install prefix.
	const QString victronQmlDir = QCoreApplication::applicationDirPath() + QStringLiteral("/Victron");
	if (QDir(victronQmlDir).exists()) {
		engine.addUrlInterceptor(new Victron::VenusOS::UrlInterceptor());
	}
	QZXing::registerQMLTypes();
	QZXing::registerQMLImageProvider(engine);
	engine.addImageProvider(Victron::VenusOS::TintedImageProvider::ProviderId,
			new Victron::VenusOS::TintedImageProvider);

	initBackend(&enableFpsCounter, &skipSplashScreen);
	perfMark("backend initialized");
	QObject::connect(&engine, &QQmlEngine::quit, &app, &QGuiApplication::quit);

	/* Force construction of screen blanker */
	Victron::VenusOS::ScreenBlanker *screenBlanker = Victron::VenusOS::ScreenBlanker::create(&engine);
	app.installEventFilter(screenBlanker);

	/* Force construction of translator */
	Victron::VenusOS::Language *languageLoader = Victron::VenusOS::Language::create(&engine);
	QObject::connect(languageLoader, &Victron::VenusOS::Language::currentLanguageChanged,
		&engine, &QQmlEngine::retranslate);
#if defined(VENUS_WEBASSEMBLY_BUILD)
	const QUrl currentLocation(QString::fromUtf8(getLocationHrefUtf8()));
	const QString fontUrlPrefix = currentLocation.host().contains(QStringLiteral("vrm.victronenergy.com"))
		? QStringLiteral("https://updates.victronenergy.com/fonts/") // VRM specific fonts location
		: QStringLiteral("%1://%2%3/fonts/")
			.arg(currentLocation.scheme(),
				currentLocation.host(),
				currentLocation.port() >= 0 ? QStringLiteral(":%1").arg(currentLocation.port()) : QString());
	languageLoader->setFontUrlPrefix(fontUrlPrefix);
#endif
	languageLoader->init(); // load the translation catalogue.
	perfMark("translations loaded");

	/* Force construction of gui plugin loader */
	Victron::VenusOS::GuiPluginLoader *guiPluginLoader = Victron::VenusOS::GuiPluginLoader::create(&engine);

	/* Force construction of fps counter */
	Victron::VenusOS::FrameRateModel* fpsCounter = Victron::VenusOS::FrameRateModel::create();

	QQmlComponent component(&engine, QUrl(QStringLiteral("qrc:/venus-gui-v2/Main.qml")));
	perfMark("Main.qml compiled");
	if (component.isError()) {
		qWarning() << component.errorString();
		return EXIT_FAILURE;
	}

	QScopedPointer<QObject> object(component.beginCreate(engine.rootContext()));
	perfMark("root object instantiated (beginCreate)");
	const auto window = qobject_cast<QQuickWindow *>(object.data());

#if defined(VENUS_WEBASSEMBLY_BUILD)
	QObject::connect(window, &QQuickWindow::activeFocusItemChanged, [window] {
		const bool acceptsInputMethod = window->activeFocusItem() != nullptr && (window->activeFocusItem()->flags() & QQuickItem::ItemAcceptsInputMethod);
		setInputMethodActive(acceptsInputMethod);
	});
#endif

	if (!window) {
		component.completeCreate();
		qWarning() << "The scene root item is not a window." << object.data();
		return EXIT_FAILURE;
	}

	fpsCounter->setWindow(window);
	fpsCounter->setEnabled(enableFpsCounter);

	engine.setIncubationController(window->incubationController());

#if defined(VENUS_WEBASSEMBLY_BUILD)
	// Report when the first frame reaches the browser: this is when the QML
	// splash becomes visible, well before the asynchronously loaded scene.
	// WASM uses the single-threaded basic render loop, so a direct connection
	// is safe here.
	QObject::connect(window, &QQuickWindow::frameSwapped, window,
		[] { perfMark("first frame rendered (QML splash visible)"); },
		Qt::ConnectionType(Qt::DirectConnection | Qt::SingleShotConnection));
#endif

	/* Write to window properties here to perform any additional initialization
	   before initial binding evaluation. */
	component.completeCreate();
	perfMark("root object completed (completeCreate)");

	if (skipSplashScreen) {
		QMetaObject::invokeMethod(window, "skipSplashScreen");
	}

#if defined(VENUS_DESKTOP_BUILD)
	const bool desktop(true);
#else
	const bool desktop(false);
#endif

	window->setProperty("scaleFactor", scaleFactor);
	if (forcedWindowWidth > 0 && forcedWindowHeight > 0) {
		window->setMinimumSize(QSize(forcedWindowWidth, forcedWindowHeight));
		window->setMaximumSize(QSize(forcedWindowWidth, forcedWindowHeight));
	}
	if (desktop) {
		window->setProperty("isDesktop", true);
		window->show();
	} else {
		window->showFullScreen();
	}

	perfMark("window shown, entering event loop");
	return app.exec();
}

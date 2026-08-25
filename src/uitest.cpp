/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include <QFile>
#include <QDir>
#include <QJsonParseError>
#include <QJsonDocument>
#include <QJsonObject>
#include <QTimer>
#include <QMetaObject>
#include <QLoggingCategory>
#include <QQmlComponent>
#include <QQmlEngine>

#include <iostream>

#include "veutil/qt/ve_qitem.hpp"

#include "uitest.h"
#include "uitestutils.h"
#include "uitestcase.h"
#include "backendconnection.h"
#include "mockmanager.h"
#include "logging.h"
#include "clocktime.h"

using namespace Victron::VenusOS;

namespace {

QString configurationFilePath(const QString &dirName)
{
	const QString confName = dirName.mid(dirName.lastIndexOf('/') + 1);
	return QString(":/tests/ui/%1/%2.json").arg(dirName).arg(confName);
}

}

UiTestConfiguration::UiTestConfiguration()
{
}

UiTestConfiguration::~UiTestConfiguration()
{
}

void UiTestConfiguration::load(const QString &dirName)
{
	if (dirName.isEmpty()) {
		qCFatal(venusGuiTest) << "Cannot load empty test configuration!";
	}

	const QString filePath = configurationFilePath(dirName);

	QFile file(filePath);
	if (!file.open(QFile::ReadOnly | QFile::Text)) {
		qCFatal(venusGuiTest) << "Failed to load test configuration! Cannot open file:" << filePath;
	}

	QJsonParseError parseError;
	QJsonDocument doc = QJsonDocument::fromJson(file.readAll(), &parseError);
	if (parseError.error != QJsonParseError::NoError) {
		qCFatal(venusGuiTest) << "Failed to parse test configuration! Got parse error:"
				   << parseError.errorString() << "from file:" << filePath;
	}

	m_dirName = dirName;
	m_settings = doc.object().toVariantMap();

	qCInfo(venusGuiTest) << "Loaded test configuration:" << filePath;
}

bool UiTestConfiguration::exists(const QString &dirName)
{
	if (dirName.isEmpty()) {
		return false;
	}

	return QFile::exists(configurationFilePath(dirName));
}

// Build an ad-hoc ui-test configuration that opens one target page via a statically resolved click route.
void UiTestConfiguration::loadTargetPageNavigation(const QString &targetPage, bool captureImage)
{
	if (targetPage.isEmpty()) {
		qCFatal(venusGuiTest) << "Cannot load empty target page!";
	}

	const QString normalizedTargetPage = UiTestUtils::normalizePageUrl(targetPage);
	if (normalizedTargetPage.isEmpty()) {
		qCFatal(venusGuiTest) << "Invalid value for --ui-test:" << targetPage
				<< "- not a known test configuration directory, and not a valid page path."
				<< "Page paths must start with /pages/ and end with .qml"
				<< "(e.g. /pages/settings/PageSettingsConnectivity.qml).";
	}

	QString entryNavText;
	QList<UiTestUtils::RouteStep> resolvedSteps;
	if (!UiTestUtils::resolveTargetRoute(normalizedTargetPage, &entryNavText, &resolvedSteps)) {
		qCFatal(venusGuiTest) << "Unable to resolve navigation route to target page:" << normalizedTargetPage
				<< "- the type may not be reachable by clicking statically-identified UI"
				<< "(nav bar, list items, or StatusBar icons)."
				<< "Device-list delegates and fully dynamic URLs cannot be resolved.";
	}

	// Serialize route steps as QVariantList of { type, values, expectedPage, verify } maps for QML.
	QVariantList routeSteps;
	for (const UiTestUtils::RouteStep &step : resolvedSteps) {
		QString typeName;
		switch (step.identifier.type) {
		case UiTestUtils::ClickIdentifier::Text: typeName = QStringLiteral("text"); break;
		case UiTestUtils::ClickIdentifier::Title: typeName = QStringLiteral("title"); break;
		case UiTestUtils::ClickIdentifier::IconSource: typeName = QStringLiteral("iconSource"); break;
		case UiTestUtils::ClickIdentifier::ObjectName: typeName = QStringLiteral("objectName"); break;
		}
		routeSteps.append(QVariantMap{
			{ QStringLiteral("type"), typeName },
			{ QStringLiteral("values"), step.identifier.values },
			{ QStringLiteral("expectedPage"), step.expectedPageUrl },
			{ QStringLiteral("verify"), step.verifyMode == UiTestUtils::RouteStep::ShownType
					? QStringLiteral("type") : QStringLiteral("stack") },
		});
	}

	m_dirName = QStringLiteral("target-page");
	m_settings = {
		{ QStringLiteral("ExitWhenFinished"), true },
		{ QStringLiteral("Logging"), QStringLiteral("info") },
		{ QStringLiteral("TargetPage"), normalizedTargetPage },
		{ QStringLiteral("RouteEntryLabel"), entryNavText },
		{ QStringLiteral("RouteSteps"), routeSteps },
		{ QStringLiteral("CaptureImage"), captureImage },
		{ QStringLiteral("Tests"), QStringList{ QStringLiteral("tst_target_page.qml") } },
		{ QStringLiteral("Steps"), QVariantMap{
			{ QStringLiteral("WaitUntil"), QVariantMap{
				{ QStringLiteral("DefaultTimeout"), 5000 },
			}},
			{ QStringLiteral("CaptureAndCompare"), QVariantMap{
				{ QStringLiteral("ImageDir"), QStringLiteral("image-captures") },
			}},
		}},
	};

	qCInfo(venusGuiTest) << "Using single-page UI navigation mode for target page:" << normalizedTargetPage
			<< "with" << routeSteps.count() << "route steps";
}

QString UiTestConfiguration::dirName() const
{
	return m_dirName;
}

const QVariantMap &UiTestConfiguration::settingsMap() const
{
	return m_settings;
}

QString UiTestConfiguration::mockConfiguration() const
{
	// An empty value is not a configuration; treating it as one would suppress the default
	// configuration and leave the mock backend with no values at all.
	return m_settings.value("MockConfiguration").toString();
}

UiTest* UiTest::create(QQmlEngine *, QJSEngine *)
{
	static UiTest* object = new UiTest();
	return object;
}

UiTest::UiTest(QObject *parent)
	: QObject(parent)
{
}

void UiTest::loadConfiguration(const UiTestConfiguration &conf)
{
	setTargetPageWarningMonitoringEnabled(false);

	m_settings = conf.settingsMap();
	m_relativeTestDir = conf.dirName();
	m_passCount = 0;
	m_failCount = 0;
	m_runtimeQmlErrorCount = 0;
	m_elapsed = 0;
	m_recordedQmlWarnings.clear();

	// Read general configuration values.
	const QVariant logLevel = settingValue("Logging");
	if (logLevel.isValid()) {
		qWarning() << "UI test: enable" << logLevel << "logging";
		QLoggingCategory::setFilterRules(QString("venus.gui.test.%1=true").arg(logLevel.toString()));
	}

	BackendConnection *backend = BackendConnection::create();
	if (backend->type() == BackendConnection::MockSource) {
		MockManager *mockManager = MockManager::create();
		const QString mockConfiguration = conf.mockConfiguration();
		if (!mockConfiguration.isEmpty() && !mockManager->loadConfiguration(mockConfiguration)) {
			// Nothing else will load a configuration: main() skips the default because this test
			// names one. Without this the test would run against an empty mock backend, and a
			// UI test run would happily photograph a thousand blank screens and report no
			// failures.
			qCFatal(venusGuiTest) << "UI test" << conf.dirName()
					<< "specifies a mock configuration that could not be loaded:" << mockConfiguration;
		}

		// Mock timers default off during a UI test: the mock data randomizers would otherwise
		// change values between runs, and the image comparisons of captured screens would fail.
		// A test of timer-driven behaviour can turn them on with MockTimersActive.
		mockManager->setTimersActive(settingValue("MockTimersActive").toBool());
	}

	// UI animations default off for deterministic visual captures. Honor an explicit
	// UIAnimations opt-in so performance tests can measure motion. Do this after mock
	// configuration so the test JSON overrides setup-common.json. --animation alone
	// does not override this backend setting.
	if (backend->type() != BackendConnection::UnknownSource && VeQItems::getRoot()) {
		if (VeQItem *uiAnimationsItem = VeQItems::getRoot()->itemGet(
					backend->serviceUidForType("settings") + "/Settings/Gui2/UIAnimations")) {
			const QVariant uiAnimations = settingValue("UIAnimations");
			uiAnimationsItem->setValue(uiAnimations.isValid() ? uiAnimations.toInt() : 0);
		}
	}

	// Read 'Tests' configuration values.
	m_testFileNames = m_settings.value("Tests").toStringList();
	if (m_testFileNames.isEmpty()) {
		qCFatal(venusGuiTest) << "UiTest: no tests have been defined in test:" << conf.dirName();
	}

	emit testCaseCountChanged();
	setStatus(Ready);
}

void UiTest::setHeadless(bool headless)
{
	m_headless = headless;
}

bool UiTest::isHeadless() const
{
	return m_headless;
}

bool UiTest::addCaptureName(const QString &name)
{
	if (m_captureNames.contains(name)) {
		return false;
	}
	m_captureNames.insert(name);
	return true;
}

void UiTest::start()
{
	if (m_status != Ready) {
		qCWarning(venusGuiTest) << "UI test is not in ready state!";
		return;
	}

	// Stop ClockTime updates so that the time changes do not interfere with test image comparisons.
	ClockTime::create()->setUpdatesActive(false);
	ClockTime::create()->setClockTime(1);

	qCInfo(venusGuiTest) << "Starting UI tests...";
	setTargetPageWarningMonitoringEnabled(isTargetPageMode());
	m_captureNames.clear();

	if (m_headless) {
		// No images are saved, so there is no image directory to prepare.
		qCInfo(venusGuiTest) << "Headless mode: captured images will not be saved or compared.";
		m_currentTestIndex = -1;
		QTimer::singleShot(0, this, &UiTest::startNextTestCase);
		return;
	}

	QDir imageDir(CaptureAndCompareStep::absoluteImagePath(QString()));
	const QString imageDirPath = imageDir.absolutePath();
	qCInfo(venusGuiTest) << "Image captures will be saved to" << imageDirPath;
	// A page-path run saves at most one image, named after the page. Keep existing images, so
	// that several runs can save into the same directory.
	if (!imageDir.isEmpty() && !isTargetPageMode()) {
		// The image directory is non-empty. Clear it if it seems safe to do so, i.e. if its parent
		// is the application working directory, and not an arbitrary directory on the filesystem.
		const QString appWorkingDir = QDir().absolutePath();
		const QString dirName = imageDir.dirName();
		if (imageDir.cdUp() && imageDir.absolutePath() == appWorkingDir) {
			qCInfo(venusGuiTest) << "Image capture directory is non-empty, clearing contents...";
			if (!imageDir.cd(dirName) || !imageDir.removeRecursively()) {
				qCFatal(venusGuiTest) << "Failed to delete directory!";
			}
			if (!imageDir.mkpath(imageDirPath)) {
				qCFatal(venusGuiTest) << "Failed to re-make image capture path:" << imageDirPath;
			}
		} else {
			qCFatal(venusGuiTest) << qPrintable(QStringLiteral("Cannot capture images, directory %1 is not empty and cannot be auto-deleted!")
					.arg(imageDirPath));
		}
	}

	m_currentTestIndex = -1;
	QTimer::singleShot(0, this, &UiTest::startNextTestCase);
}

void UiTest::startNextTestCase()
{
	if (m_status == Ready) {
		setStatus(Running);
	}
	if (m_status != Running) {
		qCWarning(venusGuiTest) << "UiTest is not running!";
		return;
	}

	m_currentTestIndex++;
	if (m_currentTestIndex < m_testFileNames.count()) {
		const QString &testFileName = m_testFileNames.at(m_currentTestIndex);
		UiTestCase *testCase = nullptr;
		bool failedToLoad = false;
		const QUrl url = QString("qrc:/qt/qml/Victron/UiTest/tests/ui/%1/%2").arg(m_relativeTestDir).arg(testFileName);
		QQmlComponent component(qmlEngine(this), url, this);
		if (component.isError()) {
			failedToLoad = true;
			qCWarning(venusGuiTest) << qPrintable(QStringLiteral("Failed to load test '%1', url: %2")
					.arg(testFileName).arg(component.url().toString()));
			for (const QQmlError &qmlError : component.errors()) {
				qCWarning(venusGuiTest) << qPrintable(QString("\t %1").arg(qmlError.toString()));
			}
		} else {
			QVariantMap properties;
			const QString testName = testFileName.mid(0, testFileName.lastIndexOf('.')); // strip extension
			properties.insert(QStringLiteral("name"), testName);
			QObject *testObject = component.createWithInitialProperties(properties);
			if (testObject) {
				testCase = qobject_cast<UiTestCase*>(testObject);
				if (!testCase) {
					failedToLoad = true;
					qCWarning(venusGuiTest) << qPrintable(QStringLiteral("Root type is not TestCase in '%1', url: %2")
							.arg(testFileName).arg(component.url().toString()));
				}
			} else {
				failedToLoad = true;
				qCWarning(venusGuiTest) << qPrintable(QStringLiteral("Failed to create TestCase object for '%1', url: %2")
						.arg(testFileName).arg(component.url().toString()));
				for (const QQmlError &qmlError : component.errors()) {
					qCWarning(venusGuiTest) << qPrintable(QString("\t %1").arg(qmlError.toString()));
				}
			}
		}
		if (testCase) {
			connect(testCase, &UiTestCase::finished, this, &UiTest::testCaseFinished);
			testCase->start();
		} else {
			if (failedToLoad) {
				++m_failCount;
			}
			qCInfo(venusGuiTest) << "Skipping to next test!";
			QTimer::singleShot(0, this, &UiTest::startNextTestCase);
		}
	} else {
		const int totalSeconds = m_elapsed / 1000;
		const QString durationText = totalSeconds <= 0
				? QStringLiteral("%1ms").arg(m_elapsed)
				: QStringLiteral("%1m %2s")
					.arg(totalSeconds / 60)
					.arg(totalSeconds < 60 ? totalSeconds : totalSeconds % 60);
		const QString resultText = QStringLiteral("All tests finished: %1 steps passed, %2 steps failed, %3 runtime QML errors, in %4")
				.arg(m_passCount)
				.arg(m_failCount)
				.arg(m_runtimeQmlErrorCount)
				.arg(durationText);
		qCInfo(venusGuiTest) << qPrintable(resultText);
		qCInfo(venusGuiTest) << "********************************************************";
		setTargetPageWarningMonitoringEnabled(false);

		const int exitCode = UiTestUtils::exitCodeForFailures(m_failCount, m_runtimeQmlErrorCount);
		// Print the result whatever the logging setting.
		// CI looks for this line to know that a UI test run ran to the end.
		const QString summaryText = QStringLiteral("UI test '%1' %2: %3")
				.arg(m_relativeTestDir)
				.arg(exitCode != 0 ? QStringLiteral("FAILED") : QStringLiteral("PASSED"))
				.arg(resultText);
		std::ostream &stream = exitCode != 0 ? std::cerr : std::cout;
		stream << qPrintable(summaryText) << std::endl;

		setStatus(Finished);
		if (exitWhenFinished()) {
			qApp->exit(exitCode);
		}
	}
}

void UiTest::testCaseFinished(int passCount, int failCount, int elapsed)
{
	m_passCount += passCount;
	m_failCount += failCount;
	m_elapsed += elapsed;

	if (UiTestCase *testCase = qobject_cast<UiTestCase *>(sender())) {
		testCase->disconnect(this);
		testCase->deleteLater();
		startNextTestCase();
	}
}

UiTest::Status UiTest::status() const
{
	return m_status;
}

void UiTest::setStatus(Status status)
{
	if (m_status != status) {
		m_status = status;
		emit statusChanged();
	}
}

int UiTest::testCaseCount() const
{
	return m_testFileNames.count();
}

bool UiTest::exitWhenFinished() const
{
	return settingValue("ExitWhenFinished").toBool();
}

bool UiTest::isTargetPageMode() const
{
	return m_relativeTestDir == QStringLiteral("target-page")
			&& m_settings.contains(QStringLiteral("TargetPage"));
}

void UiTest::setTargetPageWarningMonitoringEnabled(bool enabled)
{
	if (enabled) {
		if (m_qmlWarningsConnection) {
			return;
		}
		if (QQmlEngine *engine = qmlEngine(this)) {
			m_qmlWarningsConnection = connect(engine, &QQmlEngine::warnings, this, &UiTest::onQmlWarnings);
		}
	} else if (m_qmlWarningsConnection) {
		disconnect(m_qmlWarningsConnection);
		m_qmlWarningsConnection = QMetaObject::Connection();
	}
}

void UiTest::onQmlWarnings(const QList<QQmlError> &warnings)
{
	if (!isTargetPageMode()) {
		return;
	}

	QStringList newWarnings;
	m_runtimeQmlErrorCount += UiTestUtils::countNewRuntimeQmlWarnings(
			warnings, &m_recordedQmlWarnings, &newWarnings);
	for (const QString &warningText : newWarnings) {
		qCWarning(venusGuiTest) << qPrintable(QStringLiteral("Target-page runtime QML error: %1").arg(warningText));
	}
}

QVariant UiTest::settingValue(const QString &key, const QVariant &defaultValue) const
{
	const QVariant v = m_settings.value(key);
	return v.isValid() ? v : defaultValue;
}

/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include <QtQuickTest/quicktest.h>
#include <QQmlContext>
#include <QQmlEngine>
#include <QSignalBlocker>

#include "appfileuploader.h"
#include "backendconnection.h"
#include "baseextensionmanager.h"
#include "testutils.h"

namespace Victron {
namespace VenusOS {

// Stands in for the browser's file picker and upload, which only a WebAssembly build has, so that
// the tests can follow what the extension manager does with a file that is chosen in a browser.
class FakeAppFileUploader : public AppFileUploader
{
	Q_OBJECT
	// The CapabilityRef of each upload, oldest first.
	Q_PROPERTY(QStringList uploads READ uploads NOTIFY uploadsChanged FINAL)

public:
	using AppFileUploader::AppFileUploader;

	bool supported() const override { return true; }
	void chooseFile(const QString &) override {}

	void upload(const QString &capabilityRef) override
	{
		if (uploading()) {
			return;
		}
		setUploading(true);
		m_uploads.append(capabilityRef);
		Q_EMIT uploadsChanged();
	}

	QStringList uploads() const { return m_uploads; }

	// As if the user had chosen the file in the browser's file picker.
	Q_INVOKABLE void chooseTestFile(const QString &fileName, qint64 fileSize)
	{
		handleFileChosen(fileName, fileSize);
	}

	// Sets the chosen file without telling the extension manager, so that the test can write the
	// replies to the file's start request itself.
	Q_INVOKABLE void setTestFile(const QString &fileName, qint64 fileSize)
	{
		const QSignalBlocker blocker(this);
		handleFileChosen(fileName, fileSize);
	}

	Q_INVOKABLE void finishUpload() { handleUploadFinished(); }

Q_SIGNALS:
	void uploadsChanged();

private:
	QStringList m_uploads;
};

// Gives the tests access to the extension manager's requests and timers, so that they can test
// replies and time-outs that the mock does not make.
class ExtensionManagerTestHelper : public QObject
{
	Q_OBJECT

public:
	// Replaces the manager's uploader with a FakeAppFileUploader, as if the GUI ran in a browser.
	// Call this before the uploader is used.
	Q_INVOKABLE QObject *useFakeUploader(QObject *manager) const
	{
		BaseExtensionManager *m = qobject_cast<BaseExtensionManager *>(manager);
		FakeAppFileUploader *uploader = new FakeAppFileUploader(m);
		QQmlEngine::setObjectOwnership(uploader, QQmlEngine::CppOwnership);
		m->setUploader(uploader);
		return uploader;
	}

	// Makes the manager wait for the replies to start requests that it has not written.
	Q_INVOKABLE void setPendingRequests(QObject *manager, const QStringList &requestIds,
			const QString &lastRequestId = QString()) const
	{
		BaseExtensionManager *m = qobject_cast<BaseExtensionManager *>(manager);
		m->m_requestIds = requestIds;
		if (!lastRequestId.isEmpty()) {
			m->m_lastRequestId = lastRequestId;
		}
		m->m_requestPending = true;
		m->update();
	}

	Q_INVOKABLE QStringList requestIds(QObject *manager) const
	{
		return qobject_cast<BaseExtensionManager *>(manager)->m_requestIds;
	}

	Q_INVOKABLE void restartRequestTimeout(QObject *manager, int interval) const
	{
		qobject_cast<BaseExtensionManager *>(manager)->m_requestTimeout.start(interval);
	}

	Q_INVOKABLE void setOwnSessionTimeout(QObject *manager, int interval) const
	{
		qobject_cast<BaseExtensionManager *>(manager)->m_ownSessionTimeout.setInterval(interval);
	}

	Q_INVOKABLE void setDismissRetryInterval(QObject *manager, int interval) const
	{
		qobject_cast<BaseExtensionManager *>(manager)->m_dismissRetryTimer.setInterval(interval);
	}

	Q_INVOKABLE bool keepAliveRunning(QObject *manager) const
	{
		return qobject_cast<BaseExtensionManager *>(manager)->m_keepAliveTimer.isActive();
	}

	Q_INVOKABLE bool dismissRetryRunning(QObject *manager) const
	{
		return qobject_cast<BaseExtensionManager *>(manager)->m_dismissRetryTimer.isActive();
	}

	Q_INVOKABLE void cancelUnusedSession(QObject *manager, const QString &sessionId) const
	{
		qobject_cast<BaseExtensionManager *>(manager)->cancelUnusedSession(sessionId);
	}

public slots:
	void qmlEngineAvailable(QQmlEngine *engine)
	{
		engine->rootContext()->setContextProperty(QStringLiteral("ExtensionManagerTestHelper"), this);
	}
};

}
}

int main(int argc, char **argv)
{
	Victron::VenusOS::ExtensionManagerTestHelper helper;
	Victron::VenusOS::BackendConnection::create()->setType(Victron::VenusOS::BackendConnection::MockSource);

	QTEST_SET_MAIN_SOURCE_PATH
	return quick_test_main_with_setup(argc, argv, "tst_extensionmanager",
			resolveTestSourceDir("extensionmanager", argv[0]).toLocal8Bit().constData(), &helper);
}

#include "tst_extensionmanager.moc"

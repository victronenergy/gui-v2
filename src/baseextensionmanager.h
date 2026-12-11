/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#ifndef VICTRON_VENUSOS_BASEEXTENSIONMANAGER_H
#define VICTRON_VENUSOS_BASEEXTENSIONMANAGER_H

#include <QHash>
#include <QJsonObject>
#include <QList>
#include <QObject>
#include <QPair>
#include <QPointer>
#include <QQuickItem>
#include <QString>
#include <QStringList>
#include <QTimer>
#include <QVariant>
#include <qqmlintegration.h>

#include <veutil/qt/ve_qitem_child_model.hpp>
#include <veutil/qt/ve_qitem_sort_table_model.hpp>
#include <veutil/qt/ve_qitem_table_model.hpp>
#include <veutil/qt/ve_quick_item.hpp>

#include <optional>

#include "appfileuploader.h"

namespace Victron {

namespace VenusOS {

/*
	The details of an app or partner pack file, from the review of a file exchange session. A value
	that is missing, or that cannot be read, is "" or 0. valid is false when there is no review.

	QML requires the name of a value type to start with a lower-case letter.
*/
class appFileReview
{
	Q_GADGET
	QML_ELEMENT
	Q_PROPERTY(bool valid MEMBER valid FINAL)
	Q_PROPERTY(QString appName MEMBER appName FINAL)
	Q_PROPERTY(QString version MEMBER version FINAL)
	Q_PROPERTY(QString minVenusOs MEMBER minVenusOs FINAL)
	Q_PROPERTY(QString description MEMBER description FINAL)
	Q_PROPERTY(QString company MEMBER company FINAL)
	Q_PROPERTY(QString website MEMBER website FINAL)
	Q_PROPERTY(QString license MEMBER license FINAL)
	Q_PROPERTY(QString installedVersion MEMBER installedVersion FINAL)
	// The size of the file in bytes.
	Q_PROPERTY(double appSize MEMBER appSize FINAL)
	// The VenusOS.ExtensionManager_Component_* flags of the parts that the file contains.
	Q_PROPERTY(int components MEMBER components FINAL)

public:
	bool operator==(const appFileReview &other) const = default;

	bool valid = false;
	QString appName;
	QString version;
	QString minVenusOs;
	QString description;
	QString company;
	QString website;
	QString license;
	QString installedVersion;
	double appSize = 0;
	int components = 0;
};

/*
	The C++ part of ExtensionManager. ExtensionManager.qml adds the texts that it shows, and shows
	them in toasts.

	This follows the apps and the partner pack that venus-extension-manager has installed, and its
	file exchange session, which adds an app or a partner pack, or updates an app.

	There is at most one session, and every GUI (the GX display, and each remote console) sees it,
	but only the GUI that started it follows it. In a browser, the file is sent from here, so that
	it is still sent after the user leaves the Apps page.
*/
class BaseExtensionManager : public QObject
{
	Q_OBJECT
	QML_ELEMENT
	Q_PROPERTY(QString serviceUid READ serviceUid CONSTANT FINAL)

	// One of VenusOS.ExtensionManager_Mode_*, or 0 when venus-extension-manager is not running.
	Q_PROPERTY(int mode READ mode NOTIFY modeChanged FINAL)
	Q_PROPERTY(bool running READ running NOTIFY runningChanged FINAL)

	// The installed apps, sorted by name. Each row's item is an app's /AppName. Its parent's uid
	// ends with /GxApps/<AppId>.
	Q_PROPERTY(VeQItemSortTableModel *appsModel READ appsModel CONSTANT FINAL)

	// A partner pack is not listed in appsModel, and at most one can be installed.
	Q_PROPERTY(bool partnerPackInstalled READ partnerPackInstalled NOTIFY partnerPackInstalledChanged FINAL)

	// The number of installed apps that are in use.
	Q_PROPERTY(int enabledAppCount READ enabledAppCount NOTIFY enabledAppCountChanged FINAL)

	// The installed Venus OS version, such as "v3.70~20", or "" if it is not known.
	Q_PROPERTY(QString firmwareVersion READ firmwareVersion NOTIFY firmwareVersionChanged FINAL)

	// The file exchange session.
	Q_PROPERTY(QString sessionId READ sessionId NOTIFY sessionIdChanged FINAL)
	// "app-install", "app-update" or "component-install", or "" when there is no session.
	Q_PROPERTY(QString action READ action NOTIFY actionChanged FINAL)
	Q_PROPERTY(bool isAppSession READ isAppSession NOTIFY isAppSessionChanged FINAL)
	Q_PROPERTY(bool isUpdate READ isUpdate NOTIFY isUpdateChanged FINAL)
	// One of VenusOS.FileExchange_State_*.
	Q_PROPERTY(int sessionState READ sessionState NOTIFY sessionStateChanged FINAL)
	Q_PROPERTY(bool sessionActive READ sessionActive NOTIFY sessionActiveChanged FINAL)
	Q_PROPERTY(bool sessionEnded READ sessionEnded NOTIFY sessionEndedChanged FINAL)
	// The details of the file, from /FileExchange/Session/Review.
	Q_PROPERTY(Victron::VenusOS::appFileReview review READ review NOTIFY reviewChanged FINAL)
	Q_PROPERTY(int errorCode READ errorCode NOTIFY errorCodeChanged FINAL)
	Q_PROPERTY(QString error READ error NOTIFY errorChanged FINAL)
	Q_PROPERTY(bool canConfirm READ canConfirm NOTIFY canConfirmChanged FINAL)
	// In review, CanConfirm is 0 when there is not enough storage for the file, and also once the
	// session has been confirmed.
	Q_PROPERTY(bool notEnoughStorage READ notEnoughStorage NOTIFY notEnoughStorageChanged FINAL)
	Q_PROPERTY(bool canCancel READ canCancel NOTIFY canCancelChanged FINAL)
	Q_PROPERTY(bool transferReady READ transferReady NOTIFY transferReadyChanged FINAL)
	Q_PROPERTY(QString capabilityRef READ capabilityRef NOTIFY capabilityRefChanged FINAL)
	Q_PROPERTY(QString filename READ filename NOTIFY filenameChanged FINAL)
	// The file's size in bytes, or -1 if it is not known.
	Q_PROPERTY(qreal fileSize READ fileSize NOTIFY fileSizeChanged FINAL)
	Q_PROPERTY(qreal bytesTransferred READ bytesTransferred NOTIFY bytesTransferredChanged FINAL)

	Q_PROPERTY(bool installAvailable READ installAvailable NOTIFY installAvailableChanged FINAL)
	Q_PROPERTY(int installUnavailableReason READ installUnavailableReason NOTIFY installUnavailableReasonChanged FINAL)
	// The size in bytes of the largest file that can be added, or 0 if venus-extension-manager has
	// not published it.
	Q_PROPERTY(qreal installMaxTransferSize READ installMaxTransferSize NOTIFY installMaxTransferSizeChanged FINAL)
	Q_PROPERTY(bool updateAvailable READ updateAvailable NOTIFY updateAvailableChanged FINAL)
	Q_PROPERTY(int updateUnavailableReason READ updateUnavailableReason NOTIFY updateUnavailableReasonChanged FINAL)
	// The size in bytes of the largest file that can update an app, or 0 if venus-extension-manager
	// has not published it.
	Q_PROPERTY(qreal updateMaxTransferSize READ updateMaxTransferSize NOTIFY updateMaxTransferSizeChanged FINAL)

	// True while waiting for the reply to a start request that this GUI wrote, for up to 10
	// seconds.
	Q_PROPERTY(bool requestPending READ requestPending NOTIFY requestPendingChanged FINAL)

	// The id of the last session that this GUI started.
	Q_PROPERTY(QString ownSessionId READ ownSessionId WRITE setOwnSessionId NOTIFY ownSessionIdChanged FINAL)
	Q_PROPERTY(bool isOwnSession READ isOwnSession NOTIFY isOwnSessionChanged FINAL)
	// True while this GUI's own session is starting: until venus-extension-manager has replied, and
	// has published the session as an active app session. If the session has not been published 10
	// seconds after the reply, it is no longer waited for.
	Q_PROPERTY(bool ownSessionStarting READ ownSessionStarting NOTIFY ownSessionStartingChanged FINAL)

	// The review of the current session. It is kept after the review step, while the session lasts.
	Q_PROPERTY(Victron::VenusOS::appFileReview sessionReview READ sessionReview NOTIFY sessionReviewChanged FINAL)

	// The Apps page, while it exists.
	Q_PROPERTY(QQuickItem *appsPage READ appsPage WRITE setAppsPage NOTIFY appsPageChanged FINAL)

	// Sends the file from the browser, when gui-v2 runs in a browser.
	Q_PROPERTY(Victron::VenusOS::AppFileUploader *uploader READ uploader CONSTANT FINAL)

	Q_PROPERTY(bool canStartInstall READ canStartInstall NOTIFY canStartInstallChanged FINAL)
	Q_PROPERTY(bool canStartUpdate READ canStartUpdate NOTIFY canStartUpdateChanged FINAL)
	// Apps can also be removed in safe mode, but not during a session, as venus-extension-manager
	// refuses to remove an app then. This GUI's own session counts from when it is requested.
	Q_PROPERTY(bool canRemoveApp READ canRemoveApp NOTIFY canRemoveAppChanged FINAL)

	// The address of the upload page, which a phone opens from the QR code, or "" when there is
	// no address.
	Q_PROPERTY(QString uploadUrl READ uploadUrl NOTIFY uploadUrlChanged FINAL)

	// The GX device's IP address on the local network, or "" if it has none.
	Q_PROPERTY(QString gxAddress READ gxAddress NOTIFY gxAddressChanged FINAL)

	friend class ExtensionManagerTestHelper;

public:
	explicit BaseExtensionManager(QObject *parent = nullptr);
	~BaseExtensionManager() override;

	QString serviceUid() const { return m_serviceUid; }
	int mode() const { return m_state.mode; }
	bool running() const { return m_state.running; }
	VeQItemSortTableModel *appsModel() const { return m_appsModel; }
	bool partnerPackInstalled() const { return m_state.partnerPackInstalled; }
	int enabledAppCount() const { return m_state.enabledAppCount; }
	QString firmwareVersion() const { return m_state.firmwareVersion; }
	QString sessionId() const { return m_state.sessionId; }
	QString action() const { return m_state.action; }
	bool isAppSession() const { return m_state.isAppSession; }
	bool isUpdate() const { return m_state.isUpdate; }
	int sessionState() const { return m_state.sessionState; }
	bool sessionActive() const { return m_state.sessionActive; }
	bool sessionEnded() const { return m_state.sessionEnded; }
	appFileReview review() const { return m_state.review; }
	int errorCode() const { return m_state.errorCode; }
	QString error() const { return m_state.error; }
	bool canConfirm() const { return m_state.canConfirm; }
	bool notEnoughStorage() const { return m_state.notEnoughStorage; }
	bool canCancel() const { return m_state.canCancel; }
	bool transferReady() const { return m_state.transferReady; }
	QString capabilityRef() const { return m_state.capabilityRef; }
	QString filename() const { return m_state.filename; }
	qreal fileSize() const { return m_state.fileSize; }
	qreal bytesTransferred() const { return m_state.bytesTransferred; }
	bool installAvailable() const { return m_state.installAvailable; }
	int installUnavailableReason() const { return m_state.installUnavailableReason; }
	qreal installMaxTransferSize() const { return m_state.installMaxTransferSize; }
	bool updateAvailable() const { return m_state.updateAvailable; }
	int updateUnavailableReason() const { return m_state.updateUnavailableReason; }
	qreal updateMaxTransferSize() const { return m_state.updateMaxTransferSize; }
	bool requestPending() const { return m_state.requestPending; }
	QString ownSessionId() const { return m_ownSessionId; }
	void setOwnSessionId(const QString &ownSessionId);
	bool isOwnSession() const { return m_state.isOwnSession; }
	bool ownSessionStarting() const { return m_state.ownSessionStarting; }
	appFileReview sessionReview() const { return m_state.sessionReview; }
	QQuickItem *appsPage() const { return m_appsPage; }
	void setAppsPage(QQuickItem *appsPage);
	AppFileUploader *uploader() const { return m_uploader; }
	bool canStartInstall() const { return m_state.canStartInstall; }
	bool canStartUpdate() const { return m_state.canStartUpdate; }
	bool canRemoveApp() const { return m_state.canRemoveApp; }
	QString uploadUrl() const { return m_state.uploadUrl; }
	QString gxAddress() const { return m_state.gxAddress; }

	// Starts adding an app or a partner pack, or updating the app whose AppId is updateAppId. In a
	// browser, the file is chosen first, and the session starts when it has been chosen. Call this
	// from a click handler, as the browser opens its file picker only for a user action.
	Q_INVOKABLE void startSession(const QString &updateAppId);
	Q_INVOKABLE void startInstall();
	Q_INVOKABLE void startUpdate(const QString &appId);
	Q_INVOKABLE void confirm();
	Q_INVOKABLE void cancel();
	Q_INVOKABLE void dismiss();

	// Shows a toast that says that the app whose AppId is appId was removed, once the app is no
	// longer listed and the UI is shown.
	Q_INVOKABLE void watchRemoval(const QString &appId, const QString &appTitle);

	Q_INVOKABLE bool isPartnerPackFile(const QString &filename) const;
	// Only an app can be updated, and at most one partner pack can be installed.
	Q_INVOKABLE QString fileTypes(bool forUpdate) const;
	// An app gives its own company, so this does not prove that Victron Energy made the app.
	Q_INVOKABLE bool isVictronCompany(const QString &company) const;
	// Anything after the numbers, such as "~20" in "v3.70~20", is ignored, so a beta of a version
	// counts as that version. A version that cannot be read counts as new enough.
	Q_INVOKABLE bool versionAtLeast(const QString &version, const QString &minimum) const;
	Q_INVOKABLE QString displayVersion(const QString &version) const;
	Q_INVOKABLE QString formatSize(double bytes) const;
	// Returns a review that is not valid if json is not a JSON object.
	Q_INVOKABLE Victron::VenusOS::appFileReview parseReview(const QString &json) const;
	// Returns "" for text that is not a website, such as an email address.
	Q_INVOKABLE QString websiteUrl(const QString &website) const;

Q_SIGNALS:
	void modeChanged();
	void runningChanged();
	void partnerPackInstalledChanged();
	void enabledAppCountChanged();
	void firmwareVersionChanged();
	void sessionIdChanged();
	void actionChanged();
	void isAppSessionChanged();
	void isUpdateChanged();
	void sessionStateChanged();
	void sessionActiveChanged();
	void sessionEndedChanged();
	void reviewChanged();
	void errorCodeChanged();
	void errorChanged();
	void canConfirmChanged();
	void notEnoughStorageChanged();
	void canCancelChanged();
	void transferReadyChanged();
	void capabilityRefChanged();
	void filenameChanged();
	void fileSizeChanged();
	void bytesTransferredChanged();
	void installAvailableChanged();
	void installUnavailableReasonChanged();
	void installMaxTransferSizeChanged();
	void updateAvailableChanged();
	void updateUnavailableReasonChanged();
	void updateMaxTransferSizeChanged();
	void requestPendingChanged();
	void ownSessionIdChanged();
	void isOwnSessionChanged();
	void ownSessionStartingChanged();
	void sessionReviewChanged();
	void appsPageChanged();
	void canStartInstallChanged();
	void canStartUpdateChanged();
	void canRemoveAppChanged();
	void uploadUrlChanged();
	void gxAddressChanged();

	// Emitted when venus-extension-manager refuses a request that this GUI wrote.
	void requestRefused(int errorCode, const QString &error);
	// Emitted when this GUI's own session has added the app whose AppId is appId, once the app is
	// listed. A partner pack is not listed, so this is not emitted for one.
	void appAdded(const QString &appId);
	// Emitted when this GUI's own session has ended, unless it was cancelled. title is the review's
	// appName, or "" if there was no review.
	void ownSessionResult(bool failed, bool isUpdate, const QString &title, int errorCode, const QString &filename);
	// Emitted when an app whose removal is watched is no longer listed.
	void appRemoved(const QString &appTitle);
	// Emitted when the chosen file is larger than venus-extension-manager accepts.
	void fileTooLarge(bool forUpdate);
	// Emitted when the GX device or the browser did not send the file of this GUI's own session.
	// status is the HTTP status of the reply that refused the file, or 0 if there was no such reply.
	void fileNotSent(int status);

private:
	enum DataItem {
		Mode,
		FirmwareVersion,
		NetworkServices,
		SecurityProfile,
		Request,
		RequestReply,
		RequestSequence,
		ControlRequest,
		ControlReply,
		ControlSequence,
		KeepAlive,
		SessionId,
		SessionAction,
		SessionState,
		SessionReview,
		SessionErrorCode,
		SessionError,
		SessionCanConfirm,
		SessionCanCancel,
		TransferReady,
		TransferCapabilityRef,
		TransferFilename,
		TransferFileSize,
		TransferBytesTransferred,
		InstallAvailable,
		InstallUnavailableReason,
		InstallMaxTransferSize,
		UpdateAvailable,
		UpdateUnavailableReason,
		UpdateMaxTransferSize,
		DataItemCount
	};

	// The calls that are made once control returns to the event loop, so that the session's other
	// values that changed at the same time have been updated first.
	enum DeferredCall {
		HandleOwnSessionEnd = 0x01,
		FollowUpload = 0x02,
		DismissUnusedSession = 0x04,
		EmitAppAdded = 0x08,
		UpdateEnabledAppCount = 0x10,
		CheckRemovedApps = 0x20
	};

	// The values that are derived from the published values and from this GUI's own state.
	struct State {
		appFileReview review;
		appFileReview sessionReview;

		QString firmwareVersion;
		QString sessionId;
		QString action;
		QString error;
		QString capabilityRef;
		QString filename;
		QString ownSessionId;
		QString uploadUrl;
		QString gxAddress;

		qreal fileSize = -1;
		qreal bytesTransferred = 0;
		qreal installMaxTransferSize = 0;
		qreal updateMaxTransferSize = 0;

		int mode = 0;
		int enabledAppCount = 0;
		int sessionState = 0;
		int errorCode = 0;
		int installUnavailableReason = 0;
		int updateUnavailableReason = 0;

		bool running = false;
		bool partnerPackInstalled = false;
		bool isAppSession = false;
		bool isUpdate = false;
		bool sessionActive = false;
		bool sessionEnded = false;
		bool canConfirm = false;
		bool notEnoughStorage = false;
		bool canCancel = false;
		bool transferReady = false;
		bool installAvailable = false;
		bool updateAvailable = false;
		bool requestPending = false;
		bool isOwnSession = false;
		bool ownSessionStarting = false;
		bool canStartInstall = false;
		bool canStartUpdate = false;
		bool canRemoveApp = false;
		// venus-extension-manager cancels this GUI's own session if it is not kept alive while it
		// waits for the file, or while the file is checked or reviewed. While the file is
		// received, the file keeps the session alive.
		bool keepingAlive = false;
		// The session stays until it is dismissed, so the dismiss is sent again if
		// venus-extension-manager refused it, or if the request was lost, such as when the
		// connection dropped.
		bool retryingDismiss = false;
	};

	struct ListedApp {
		QString uid;
		QString appId;
		QString appName;
	};

	QVariant itemValue(DataItem item);
	State computeState();
	void update();
	template<typename T>
	bool notify(T State::*field, void (BaseExtensionManager::*signal)());

	void schedule(int calls);
	void runDeferredCalls();

	QString newRequestId() const;
	void setUploader(AppFileUploader *uploader);
	void writeJson(DataItem item, const QJsonObject &object);
	void startRequest();
	void writeRequest(const QString &action, const QJsonObject &parameters);
	void writeControl(const QString &command);
	void cancelUnusedSession(const QString &id);
	void dismissUnusedSession();
	void retryDismiss();
	std::optional<QJsonObject> replyTo(const QStringList &requestIds, DataItem replyItem);
	void takeRequestReply();
	void takeControlReply();
	void handleReply(const QJsonObject &reply);
	void sessionChanged();
	void saveReview();
	void handleOwnSessionEnd();
	void followUpload();
	void emitAppAdded();
	void checkRemovedApps();
	void updateEnabledAppCount();
	void sendKeepAlive();
	void ownSessionTimedOut();
	void fileChosen();
	void uploadFailed(int status, const QString &message);

	QList<ListedApp> listedApps() const;
	QStringList listedAppIds() const;
	QString addedAppId(const QString &appName) const;

	const QString m_serviceUid;
	VeQuickItem m_items[DataItemCount];
	VeQItemTableModel *m_appsTableModel = nullptr;
	VeQItemChildModel *m_appsChildModel = nullptr;
	VeQItemSortTableModel *m_appsModel = nullptr;
	VeQItemTableModel *m_partnerPackTableModel = nullptr;
	VeQItemChildModel *m_partnerPackChildModel = nullptr;
	VeQItemSortTableModel *m_partnerPackModel = nullptr;
	AppFileUploader *m_uploader = nullptr;
	QPointer<QQuickItem> m_appsPage;

	State m_state;
	// The values that were last notified, so that each change is notified once, even when
	// update() is called again while the changes are notified.
	State m_notified;

	// If no reply to a start request has come within 10 seconds, stop waiting for it, so that
	// another request can be started. A reply that comes later is still handled.
	QTimer m_requestTimeout;
	// Without this, a session that venus-extension-manager never publishes would stop this GUI from
	// starting another session.
	QTimer m_ownSessionTimeout;
	QTimer m_dismissRetryTimer;
	// Stops waiting for an added app to be listed.
	QTimer m_addedAppTimeout;
	QTimer m_keepAliveTimer;

	// The start requests whose replies are still handled, oldest first. A reply can come after the
	// time-out.
	QStringList m_requestIds;
	// The id of the last start request that was written.
	QString m_lastRequestId;
	bool m_requestPending = false;
	QString m_pendingControlId;
	QString m_ownSessionId;
	// The last session that was published as an active app session.
	QString m_activeSessionId;
	bool m_awaitingOwnSession = false;
	appFileReview m_savedReview;
	QString m_savedReviewId;
	// The session whose end this GUI has handled.
	QString m_handledSessionId;
	// The last session that this GUI asked venus-extension-manager to dismiss.
	QString m_dismissedSessionId;
	int m_dismissRetryCount = 0;
	// The session whose file is no longer chosen, until this GUI dismisses it.
	QString m_unusedSessionId;
	// The AppName of the app that this GUI's own session added, until the app is listed.
	QString m_addedAppName;
	// The AppIds of the apps that were listed when this GUI last confirmed a session.
	QStringList m_appIdsBeforeConfirm;
	// The session that this GUI last confirmed.
	QString m_confirmedSessionId;
	// The AppId of the app that startSession() updates, or "" if it adds an app or a partner pack.
	QString m_sessionAppId;
	// The AppIds and titles of the apps that the user removed, until they are no longer listed.
	QList<QPair<QString, QString>> m_removingApps;
	// The Enable item of each listed app, by the app's uid.
	QHash<QString, VeQuickItem *> m_enableItems;
	int m_enabledAppCount = 0;
	int m_keepAliveCount = 0;
	int m_deferredCalls = 0;

	// The last review and network services texts, and what was read from them.
	QString m_reviewText;
	appFileReview m_reviewValue;
	QString m_networkServicesText;
	QString m_networkServicesAddress;
};

} /* VenusOS */

} /* Victron */

#endif // VICTRON_VENUSOS_BASEEXTENSIONMANAGER_H

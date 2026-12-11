/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#ifndef VICTRON_VENUSOS_APPFILEUPLOADER_H
#define VICTRON_VENUSOS_APPFILEUPLOADER_H

#include <QObject>
#include <QString>
#include <qqmlintegration.h>

namespace Victron {

namespace VenusOS {

/*
	Sends an app or partner pack file from the browser to venus-extension-manager, when gui-v2 runs in a
	browser (WebAssembly).

	The browser sends the file to the site that gui-v2 was loaded from, so this works only when
	gui-v2 is loaded from the GX device itself. Other builds have no file picker, so supported is
	false there. The functions that use the browser are virtual, so that the tests can replace them.
*/
class AppFileUploader : public QObject
{
	Q_OBJECT
	QML_ELEMENT
	Q_PROPERTY(bool supported READ supported CONSTANT FINAL)
	Q_PROPERTY(QString fileName READ fileName NOTIFY fileChanged FINAL)
	Q_PROPERTY(qint64 fileSize READ fileSize NOTIFY fileChanged FINAL)
	Q_PROPERTY(bool uploading READ uploading NOTIFY uploadingChanged FINAL)

public:
	explicit AppFileUploader(QObject *parent = nullptr);
	~AppFileUploader() override;

	virtual bool supported() const;
	QString fileName() const;
	qint64 fileSize() const;
	bool uploading() const;

	// Opens the browser's file picker. Call it from a click handler, as the browser opens the picker
	// only for a user action. accept is a list of file name extensions, such as ".gx-app,.gx-partner-pack".
	Q_INVOKABLE virtual void chooseFile(const QString &accept);

	// Sends the chosen file to the file exchange session whose
	// /FileExchange/Session/Transfer/CapabilityRef is capabilityRef. Emits uploadFinished() or
	// uploadFailed(), unless clear() is called first. Does nothing while a file is being sent, or in
	// a browser with the mock backend, which simulates the transfer.
	Q_INVOKABLE virtual void upload(const QString &capabilityRef);

	// Forgets the chosen file, and stops sending it.
	Q_INVOKABLE void clear();

	// Called from JavaScript.
	void handleFileChosen(const QString &fileName, qint64 fileSize);
	void handleUploadFinished();
	void handleUploadFailed(int status, const QString &message);

Q_SIGNALS:
	void fileChanged();
	void uploadingChanged();
	void fileChosen();
	void uploadFinished();
	// status is the HTTP status of the reply that refused the file, or 0 if there was no such
	// reply. message is the reason that the GX device or the browser gave, in its own words, or ""
	// if none was given.
	void uploadFailed(int status, const QString &message);

protected:
	void setUploading(bool uploading);

private:
	QString m_fileName;
	qint64 m_fileSize = 0;
	int m_id = 0;
	bool m_uploading = false;
};

} /* VenusOS */

} /* Victron */

#endif // VICTRON_VENUSOS_APPFILEUPLOADER_H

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
	Sends an app file from the browser to venus-app-manager, when gui-v2 runs in a browser
	(WebAssembly). chooseFile() opens the browser's file picker. When the user has chosen a file,
	upload() sends it to the file exchange session whose /FileExchange/Session/Transfer/CapabilityRef
	is given: it asks to send the file, then sends it.

	The browser sends the file to the site that gui-v2 was loaded from, so this works only when
	gui-v2 is loaded from the GX device itself. Other builds have no file picker, so supported is
	false there.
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

	bool supported() const;
	QString fileName() const;
	qint64 fileSize() const;
	bool uploading() const;

	// Opens the browser's file picker. Call it from a click handler, as the browser opens the picker
	// only for a user action. accept is a list of file name extensions, such as ".gxa,.gxb".
	Q_INVOKABLE void chooseFile(const QString &accept);

	// Sends the chosen file. Emits uploadFinished() or uploadFailed().
	Q_INVOKABLE void upload(const QString &capabilityRef);

	// Forgets the chosen file.
	Q_INVOKABLE void clear();

	// Called from JavaScript.
	void handleFileChosen(const QString &fileName, qint64 fileSize);
	void handleUploadFinished();
	void handleUploadFailed(const QString &message);

Q_SIGNALS:
	void fileChanged();
	void uploadingChanged();
	void fileChosen();
	void uploadFinished();
	// message is the reason that the GX device or the browser gave, in its own words, or "" if
	// none was given.
	void uploadFailed(const QString &message);

private:
	void setUploading(bool uploading);

	QString m_fileName;
	qint64 m_fileSize = 0;
	int m_id = 0;
	bool m_uploading = false;
};

} /* VenusOS */

} /* Victron */

#endif // VICTRON_VENUSOS_APPFILEUPLOADER_H

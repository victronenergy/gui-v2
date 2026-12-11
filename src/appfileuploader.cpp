/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include "appfileuploader.h"
#include "backendconnection.h"

#include <QHash>

using namespace Victron::VenusOS;

#if defined(VENUS_WEBASSEMBLY_BUILD)
#include <emscripten.h>
#include <emscripten/bind.h>

namespace {

// The uploaders, by the id that JavaScript knows them by.
QHash<int, AppFileUploader *> &uploaders()
{
	static QHash<int, AppFileUploader *> instances;
	return instances;
}

int nextUploaderId = 1;

}

// Each uploader's chosen file is kept in JavaScript, as a File, so the file is not copied into
// the application's memory.
EM_JS(void, appFileUploaderChooseFile, (int id, const char *accept), {
	const input = document.createElement('input');
	input.type = 'file';
	input.accept = UTF8ToString(accept);
	input.style.display = 'none';
	input.addEventListener('change', () => {
		const file = input.files && input.files.length > 0 ? input.files[0] : null;
		input.remove();
		if (file) {
			Module.appFileUploaderFiles = Module.appFileUploaderFiles || {};
			Module.appFileUploaderFiles[id] = file;
			Module.jsAppFileUploaderChosen(id, file.name, file.size);
		}
	});
	input.addEventListener('cancel', () => input.remove());
	document.body.appendChild(input);
	input.click();
});

// Sends the file in two requests, as venus-extension-manager expects: the admit request asks to send a
// file of this size and name, and its reply gives the address to send the file to. The file is
// sent with its name again, as venus-extension-manager accepts only a file with the name and size that
// were admitted. The result of an upload that appFileUploaderClear() stopped is not reported, so
// that it does not affect a file that is chosen after it.
EM_JS(void, appFileUploaderUpload, (int id, const char *capabilityRef), {
	const file = Module.appFileUploaderFiles ? Module.appFileUploaderFiles[id] : null;
	if (!file) {
		Module.jsAppFileUploaderFailed(id, 0, '');
		return;
	}
	const controller = new AbortController();
	Module.appFileUploaderControllers = Module.appFileUploaderControllers || {};
	Module.appFileUploaderControllers[id] = controller;
	const reply = (response) => response.json()
		.catch(() => ({}))
		.then((json) => ({ ok: response.ok, status: response.status, json: json || {} }));
	const refused = (result) => {
		const error = new Error(result.json.message || '');
		error.status = result.status;
		return error;
	};
	const admitUrl = location.origin + '/exchange/' + encodeURIComponent(UTF8ToString(capabilityRef)) + '/admit';
	// A header value cannot hold every character, and fetch() fails on a name that has one that it
	// cannot hold, so each character that is not printable ASCII (from space to ~) is replaced.
	// The extension is kept.
	const fileName = file.name.replace(/[^ -~]/g, '_');
	fetch(admitUrl, {
		method: 'POST',
		credentials: 'same-origin',
		headers: {
			'X-Venus-Upload-Length': String(file.size),
			'X-Venus-Filename': fileName
		},
		signal: controller.signal
	}).then(reply).then((admit) => {
		if (!admit.ok || !admit.json.accepted || !admit.json.uploadUrl) {
			throw refused(admit);
		}
		const uploadUrl = new URL(admit.json.uploadUrl, location.origin);
		return fetch(uploadUrl.href, {
			method: 'PUT',
			credentials: 'same-origin',
			headers: {
				'X-Venus-Filename': fileName
			},
			body: file,
			signal: controller.signal
		}).then(reply);
	}).then((upload) => {
		if (!upload.ok || !upload.json.accepted) {
			throw refused(upload);
		}
	}).then(() => {
		if (!controller.signal.aborted) {
			Module.jsAppFileUploaderFinished(id);
		}
	}, (error) => {
		if (!controller.signal.aborted) {
			Module.jsAppFileUploaderFailed(id,
				(error && Number.isInteger(error.status)) ? error.status : 0,
				(error && error.message) ? String(error.message) : '');
		}
	});
});

EM_JS(void, appFileUploaderClear, (int id), {
	const controller = Module.appFileUploaderControllers ? Module.appFileUploaderControllers[id] : null;
	if (controller) {
		controller.abort();
		delete Module.appFileUploaderControllers[id];
	}
	if (Module.appFileUploaderFiles) {
		delete Module.appFileUploaderFiles[id];
	}
});

void jsAppFileUploaderChosen(int id, std::string fileName, double fileSize)
{
	if (AppFileUploader *uploader = uploaders().value(id)) {
		uploader->handleFileChosen(QString::fromStdString(fileName), static_cast<qint64>(fileSize));
	}
}

void jsAppFileUploaderFinished(int id)
{
	if (AppFileUploader *uploader = uploaders().value(id)) {
		uploader->handleUploadFinished();
	}
}

void jsAppFileUploaderFailed(int id, int status, std::string message)
{
	if (AppFileUploader *uploader = uploaders().value(id)) {
		uploader->handleUploadFailed(status, QString::fromStdString(message));
	}
}

EMSCRIPTEN_BINDINGS(appfileuploader_bindings) {
	using namespace emscripten;
	function("jsAppFileUploaderChosen", &jsAppFileUploaderChosen);
	function("jsAppFileUploaderFinished", &jsAppFileUploaderFinished);
	function("jsAppFileUploaderFailed", &jsAppFileUploaderFailed);
}
#endif

AppFileUploader::AppFileUploader(QObject *parent)
	: QObject(parent)
{
#if defined(VENUS_WEBASSEMBLY_BUILD)
	m_id = nextUploaderId++;
	uploaders().insert(m_id, this);
#endif
}

AppFileUploader::~AppFileUploader()
{
#if defined(VENUS_WEBASSEMBLY_BUILD)
	uploaders().remove(m_id);
	appFileUploaderClear(m_id);
#endif
}

bool AppFileUploader::supported() const
{
#if defined(VENUS_WEBASSEMBLY_BUILD)
	return true;
#else
	return false;
#endif
}

QString AppFileUploader::fileName() const
{
	return m_fileName;
}

qint64 AppFileUploader::fileSize() const
{
	return m_fileSize;
}

bool AppFileUploader::uploading() const
{
	return m_uploading;
}

void AppFileUploader::chooseFile(const QString &accept)
{
#if defined(VENUS_WEBASSEMBLY_BUILD)
	appFileUploaderChooseFile(m_id, accept.toUtf8().constData());
#else
	Q_UNUSED(accept)
#endif
}

void AppFileUploader::upload(const QString &capabilityRef)
{
	if (m_uploading) {
		return;
	}
#if defined(VENUS_WEBASSEMBLY_BUILD)
	// The mock backend simulates the transfer.
	if (BackendConnection::create()->type() == BackendConnection::MockSource) {
		return;
	}
	setUploading(true);
	appFileUploaderUpload(m_id, capabilityRef.toUtf8().constData());
#else
	Q_UNUSED(capabilityRef)
	Q_EMIT uploadFailed(0, QString());
#endif
}

void AppFileUploader::clear()
{
#if defined(VENUS_WEBASSEMBLY_BUILD)
	appFileUploaderClear(m_id);
#endif
	setUploading(false);
	if (!m_fileName.isEmpty() || m_fileSize != 0) {
		m_fileName.clear();
		m_fileSize = 0;
		Q_EMIT fileChanged();
	}
}

void AppFileUploader::handleFileChosen(const QString &fileName, qint64 fileSize)
{
	m_fileName = fileName;
	m_fileSize = fileSize;
	Q_EMIT fileChanged();
	Q_EMIT fileChosen();
}

void AppFileUploader::handleUploadFinished()
{
	setUploading(false);
	Q_EMIT uploadFinished();
}

void AppFileUploader::handleUploadFailed(int status, const QString &message)
{
	setUploading(false);
	Q_EMIT uploadFailed(status, message);
}

void AppFileUploader::setUploading(bool uploading)
{
	if (m_uploading != uploading) {
		m_uploading = uploading;
		Q_EMIT uploadingChanged();
	}
}

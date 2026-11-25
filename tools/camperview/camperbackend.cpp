/*
** Copyright (C) 2026 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include "camperbackend.h"

#include <veutil/qt/ve_qitem.hpp>
#include <veutil/qt/ve_qitems_mqtt.hpp>

#include <QHostAddress>
#include <QUrl>

namespace {

using Victron::VenusOS::CamperBackend;

// The producer id, which is the first part of every uid, as in gui-v2.
const QString ProducerId = QStringLiteral("mqtt");

CamperBackend::HeartbeatState heartbeatStateFromProducer(VeQItemMqttProducer::HeartbeatState state)
{
	switch (state) {
		case VeQItemMqttProducer::HeartbeatActive:
			return CamperBackend::HeartbeatActive;
		case VeQItemMqttProducer::HeartbeatMissing:
			return CamperBackend::HeartbeatMissing;
		case VeQItemMqttProducer::HeartbeatInactive:
			return CamperBackend::HeartbeatInactive;
	}
	return CamperBackend::HeartbeatInactive;
}

}

namespace Victron {
namespace VenusOS {

CamperBackend::CamperBackend(const Configuration &configuration, QObject *parent)
	: QObject(parent)
	, m_configuration(configuration)
{
	if (configured()) {
		open();
	} else {
		qWarning("No MQTT broker given: the illustration will show no values.");
	}
}

bool CamperBackend::configured() const
{
	return !m_configuration.address.isEmpty();
}

bool CamperBackend::ready() const
{
	return m_ready;
}

CamperBackend::HeartbeatState CamperBackend::heartbeatState() const
{
	return m_heartbeatState;
}

CamperBackend::ColorScheme CamperBackend::colorScheme() const
{
	return static_cast<ColorScheme>(m_configuration.colorScheme);
}

void CamperBackend::open()
{
	m_producer = new VeQItemMqttProducer(VeQItems::getRoot(), ProducerId, QStringLiteral("camperview"), this);

	connect(m_producer, &VeQItemMqttProducer::aboutToConnect, this, [this] {
		if (!m_configuration.token.isEmpty()) {
			m_producer->setCredentials(m_configuration.username, m_configuration.token);
		} else if (!m_configuration.username.isEmpty() || !m_configuration.password.isEmpty()) {
			m_producer->setCredentials(m_configuration.username, m_configuration.password);
		}
		m_producer->continueConnect();
	});
	connect(m_producer, &VeQItemMqttProducer::connectionStateChanged, this, [this] {
		const bool ready = m_producer->connectionState() == VeQItemMqttProducer::Ready;
		if (m_ready != ready) {
			m_ready = ready;
			emit readyChanged();
		}
	});
	connect(m_producer, &VeQItemMqttProducer::heartbeatStateChanged, this, [this] {
		const HeartbeatState state = heartbeatStateFromProducer(m_producer->heartbeatState());
		if (m_heartbeatState != state) {
			m_heartbeatState = state;
			emit heartbeatStateChanged();
		}
	});
	connect(m_producer, &VeQItemMqttProducer::errorChanged, this, [this] {
		qWarning() << "MQTT client error:" << m_producer->error();
	});

	if (!m_configuration.portalId.isEmpty()) {
		m_producer->setPortalId(m_configuration.portalId);
	}

	qInfo().noquote() << "Connecting to MQTT broker at" << m_configuration.address;
#if defined(VENUS_WEBASSEMBLY_BUILD)
	m_producer->open(QUrl(m_configuration.address), QMqttClient::MQTT_3_1);
#else
	const QStringList parts = m_configuration.address.split(QLatin1Char(':'));
	bool ok = false;
	const int port = parts.size() >= 2 ? parts.at(1).toInt(&ok) : 0;
	m_producer->open(QHostAddress(parts.first()), ok ? port : 1883);
#endif
}

}
}

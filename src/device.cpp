/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include "device.h"
#include "allservicesmodel.h"
#include "devicewatcher.h"
#include "enums.h"
#include "language.h"

#include <QQmlInfo>

using namespace Victron::VenusOS;

Device::Device(QObject *parent)
	: BaseDevice(parent)
{
	connect(this, &Device::serviceUidChanged, this, &Device::initializeFromServiceUid);
	connect(this, &Device::serviceUidChanged, this, &Device::updateWatcher);
	connect(this, &Device::serviceTypeChanged, this, &Device::updateWatcher);
	connect(this, &Device::deviceInstanceChanged, this, &Device::updateWatcher);
	connect(Language::create(), &Language::currentLanguageChanged, this, &Device::refreshName);
}

Device::Device(QObject *parent, VeQItem *serviceItem)
	: BaseDevice(parent)
{
	connect(Language::create(), &Language::currentLanguageChanged, this, &Device::refreshName);
	setServiceItem(serviceItem);
}

VeQItem *Device::serviceItem() const
{
	return m_serviceItem;
}

void Device::setServiceItem(VeQItem *serviceItem)
{
	if (!serviceItem) {
		qWarning() << "Setting invalid serviceItem for Device!";
		return;
	}
	if (m_serviceItem) {
		qWarning() << "Service item already set for" << serviceUid() << ", ignoring request to set it";
		return;
	}

	m_serviceItem = serviceItem;
	m_hasServiceItem = true;

	QStringList watchedIds = {
		QStringLiteral("DeviceInstance"),
		QStringLiteral("CustomName"),
		QStringLiteral("ProductName"),
		QStringLiteral("ProductId"),
	};
	setServiceUid(m_serviceItem->uniqueId());

	// For tanks, the fluid type may be used by refreshName(). Ideally this would be handled by a
	// TankDevice subclass, but putting it in this class allows this type to be used generically in
	// QML regardless of the service type.
	if (serviceType() == QStringLiteral("tank")) {
		watchedIds.append(QStringLiteral("FluidType"));
		connect(this, &Device::deviceInstanceChanged, this, &Device::refreshName);
	}

	for (auto it = watchedIds.begin(); it != watchedIds.end(); ++it) {
		if (VeQItem *item = m_serviceItem->itemGet(*it)) {
			serviceChildAdded(item);
		}
	}

	refreshName();
	connect(m_serviceItem, &VeQItem::childAdded, this, &Device::serviceChildAdded);
	connect(m_serviceItem, &VeQItem::childAboutToBeRemoved, this, &Device::serviceChildAboutToBeRemoved);
	emit serviceItemChanged();
}

void Device::clearServiceItem()
{
	// m_serviceItem is null both when no service was set and when the service item has been
	// deleted. In the second case the values read from it must still be cleared.
	if (!m_hasServiceItem) {
		return;
	}
	m_hasServiceItem = false;

	// If the service item was deleted, its children were deleted with it, and so were their
	// connections.
	if (m_serviceItem) {
		disconnect(m_serviceItem, nullptr, this, nullptr);
		const QStringList childIds = {
			QStringLiteral("DeviceInstance"),
			QStringLiteral("CustomName"),
			QStringLiteral("ProductName"),
			QStringLiteral("ProductId"),
			QStringLiteral("FluidType"),
		};
		for (const QString &id : childIds) {
			if (VeQItem *item = m_serviceItem->itemGet(id)) {
				disconnect(item, nullptr, this, nullptr);
			}
		}
	}
	disconnect(this, &Device::deviceInstanceChanged, this, &Device::refreshName);

	m_serviceItem = nullptr;
	m_customNameItem = nullptr;
	m_productNameItem = nullptr;
	m_fluidType = -1;
	setCustomName(QString());
	setProductName(QString());
	setProductId(0);
	setName(QString());
	if (!m_serviceUidFromWatcher) {
		// The instance belonged to the previous service. A uid found by the watcher is for the
		// requested instance, so that instance is kept; when the watcher clears the uid,
		// applyWatchedServiceUid() sets the requested instance again.
		setDeviceInstanceFromService(-1);
	}
	emit serviceItemChanged();
}

void Device::serviceChildAdded(VeQItem *child)
{
	if (child->id() == QStringLiteral("DeviceInstance")) {
		const QVariant value = child->getValue();
		if (value.isValid()) {
			setDeviceInstanceFromService(value.toInt());
		}
		connect(child, &VeQItem::valueChanged, this, [this](QVariant value) {
			setDeviceInstanceFromService(value.isValid() ? value.toInt() : -1);
		});
	} else if (child->id() == QStringLiteral("CustomName")) {
		m_customNameItem = child;
		setCustomName(child->getValue().toString());
		connect(child, &VeQItem::valueChanged, this, [this](QVariant value) {
			setCustomName(value.toString());
			refreshName();
		});
	} else if (child->id() == QStringLiteral("ProductName")) {
		m_productNameItem = child;
		setProductName(child->getValue().toString());
		connect(child, &VeQItem::valueChanged, this, [this](QVariant value) {
			setProductName(value.toString());
			refreshName();
		});
	} else if (child->id() == QStringLiteral("ProductId")) {
		setProductId(child->getValue().toInt());
		connect(child, &VeQItem::valueChanged, this, [this](QVariant value) {
			setProductId(value.toInt());
		});
	} else if (child->id() == QStringLiteral("FluidType") && serviceType() == QStringLiteral("tank")) {
		const QVariant value = child->getValue();
		if (value.isValid()) {
			m_fluidType = value.toInt();
		}
		connect(child, &VeQItem::valueChanged, this, [this](QVariant value) {
			m_fluidType = value.isValid() ? value.toInt() : -1;
			refreshName();
		});
	}
}

void Device::setDeviceInstanceFromService(int deviceInstance)
{
	// The instance read from the service (which becomes -1 when the service goes offline) is not a
	// request to look up a different device.
	const bool wasUpdating = m_updatingFromService;
	m_updatingFromService = true;
	setDeviceInstance(deviceInstance);
	m_updatingFromService = wasUpdating;
}

void Device::serviceChildAboutToBeRemoved(VeQItem *child)
{
	if (child->id() == QStringLiteral("CustomName")) {
		m_customNameItem = nullptr;
	} else if (child->id() == QStringLiteral("ProductName")) {
		m_productNameItem = nullptr;
	}
}

void Device::refreshName()
{
	// When some devices (eg. BMSes), are turned off, the custom name value changes to 'undefined'
	// before they become invalid. See https://github.com/victronenergy/gui-v2/issues/1705.
	// Check the custom name state to avoid using it when invalid.
	if (m_customNameItem
			&& m_customNameItem->getState() == VeQItem::Synchronized
			&& !customName().isEmpty()) {
		setName(customName());
	} else if (m_fluidType >= 0 && deviceInstance() >= 0) {
		//: Tank description. %1 = tank type (e.g. Fuel, Fresh water), %2 = tank device instance (a number)
		//% "%1 tank (%2)"
		setName(qtTrId("tank_description")
				.arg(Enums::create()->tank_fluidTypeToText(static_cast<Enums::Tank_Type>(m_fluidType)))
				.arg(deviceInstance()));
	} else if (m_serviceItem
			&& m_serviceItem->getState() != VeQItem::Offline
			&& ((m_customNameItem && m_customNameItem->getState() == VeQItem::Offline) || customName().isEmpty())
			&& m_productNameItem && m_productNameItem->getState() == VeQItem::Synchronized) {
		setName(productName());
	}
}

void Device::initializeFromServiceUid()
{
	const QString uid = serviceUid();
	if (m_serviceItem && m_serviceItem->uniqueId() == uid) {
		return;
	}

	// The uid has changed: drop the previous service, and stop waiting for one that has not
	// appeared yet.
	AllServicesModel *allServicesModel = AllServicesModel::create();
	disconnect(allServicesModel, nullptr, this, nullptr);
	clearServiceItem();
	if (uid.isEmpty()) {
		return;
	}

	VeQItem *serviceItem = allServicesModel->itemAt(allServicesModel->indexOf(uid));
	if (serviceItem) {
		setServiceItem(serviceItem);
	} else {
		connect(allServicesModel, &AllServicesModel::serviceAdded, this, [this](VeQItem *item) {
			if (!m_serviceItem && item->uniqueId() == serviceUid()) {
				disconnect(AllServicesModel::create(), nullptr, this, nullptr);
				setServiceItem(item);
			}
		});
	}
}

void Device::updateWatcher()
{
	// Changes made by the service, or while applying the watcher's uid, must not restart the
	// lookup.
	if (m_updatingFromService) {
		return;
	}

	// A uid that was set directly takes precedence over serviceType and deviceInstance.
	const bool uidFromWatcher = m_serviceUidFromWatcher && m_watcher && serviceUid() == m_watcher->serviceUid();
	if (!serviceUid().isEmpty() && !uidFromWatcher) {
		m_serviceUidFromWatcher = false;
		m_serviceUidSetDirectly = true;
		stopWatcher();
		return;
	}

	if (serviceUid().isEmpty() && m_serviceUidSetDirectly) {
		// A uid that was set directly has been cleared. The serviceType and deviceInstance left
		// over from that service do not request a lookup, so make sure they are cleared (the type
		// and instance normally already are); otherwise the lookup would find the same device
		// again and set its uid back.
		m_serviceUidSetDirectly = false;
		const bool wasUpdating = m_updatingFromService;
		m_updatingFromService = true;
		setServiceType(QString());
		setDeviceInstance(-1);
		m_updatingFromService = wasUpdating;
		return;
	}

	const QString type = serviceType();
	const int instance = deviceInstance();
	if (type.isEmpty() || instance < 0) {
		stopWatcher();
		if (m_serviceUidFromWatcher) {
			// The uid named a device that is no longer requested.
			const bool wasUpdating = m_updatingFromService;
			m_updatingFromService = true;
			m_serviceUidFromWatcher = false;
			assignServiceUid(QString());
			m_updatingFromService = wasUpdating;
		}
		return;
	}
	if (m_watcher && type == m_watchedServiceType && instance == m_watchedDeviceInstance) {
		// Already watching this device. If serviceUid was cleared directly, set it again.
		applyWatchedServiceUid();
		return;
	}

	if (!m_watcher) {
		m_watcher = new DeviceWatcher(this);
		connect(m_watcher, &DeviceWatcher::serviceUidChanged, this, &Device::applyWatchedServiceUid);
	}
	m_watchedServiceType = type;
	m_watchedDeviceInstance = instance;
	m_watcher->watch(type, instance);
	applyWatchedServiceUid();
}

void Device::applyWatchedServiceUid()
{
	if (!m_watcher) {
		return;
	}
	const QString uid = m_watcher->serviceUid();
	if (uid == serviceUid() && m_serviceUidFromWatcher == !uid.isEmpty()) {
		return;
	}

	// Save and restore the guard rather than reset it: this can run inside another guarded
	// section, such as setDeviceInstanceFromService() when the watcher reports synchronously.
	const bool wasUpdating = m_updatingFromService;
	m_updatingFromService = true;
	m_serviceUidFromWatcher = !uid.isEmpty();
	// The uid of a watched device can legitimately change (e.g. when a D-Bus service reconnects on
	// a different port), so do not show the warning from setServiceUid().
	assignServiceUid(uid);
	if (uid.isEmpty()) {
		// Show the requested instance while the device is not available, rather than the -1 that
		// the service may have reported as it went offline.
		setDeviceInstance(m_watchedDeviceInstance);
	}
	m_updatingFromService = wasUpdating;
}

bool Device::keepsServiceTypeWithoutUid() const
{
	// While looking up a device by type and instance, the type is kept when the device is not
	// available, so that the lookup goes on.
	return !m_watchedServiceType.isEmpty();
}

bool Device::hasDirectServiceUid() const
{
	// A uid found by the watcher can be replaced by asking for a different type.
	return !serviceUid().isEmpty() && !m_serviceUidFromWatcher;
}

void Device::stopWatcher()
{
	if (m_watcher) {
		m_watcher->stop();
	}
	m_watchedServiceType.clear();
	m_watchedDeviceInstance = -1;
}

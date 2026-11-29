/*
** Copyright (C) 2025 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#ifndef VICTRON_GUIV2_DEVICE_H
#define VICTRON_GUIV2_DEVICE_H

#include "basedevice.h"

#include <QPointer>
#include <QStringList>
#include <qqmlintegration.h>

#include <veutil/qt/ve_qitem.hpp>

namespace Victron {
namespace VenusOS {

class DeviceWatcher;

/*
	Provides a Device with property values fetched from the current backend.

	A Device created from QML can be identified in one of two ways:

	- Set serviceUid. The device is bound to that service.
	- Set serviceType and deviceInstance, and leave serviceUid unset. The device with that type and
	  instance is found in AllDevicesModel, and serviceUid is set to its uid. If the device is
	  disconnected, serviceUid is cleared (serviceType and deviceInstance are kept), and it is set
	  again when the device returns, even if it returns with a different uid.

	Setting serviceUid directly stops the lookup by serviceType and deviceInstance. Clearing a
	serviceUid that was set directly also clears serviceType and deviceInstance, so that the device
	is not looked up again by the values its service reported.
*/
class Device : public BaseDevice
{
	Q_OBJECT
	QML_ELEMENT
	Q_PROPERTY(VeQItem* serviceItem READ serviceItem NOTIFY serviceItemChanged)
public:
	// Initializes a Device with the specified service item, and sets the device properties
	// according to the values from the item. The Device does not take ownership of the item.
	Device(QObject *parent, VeQItem *serviceItem);

	// Initializes a Device without a service; the service item will be set when serviceUid is set.
	explicit Device(QObject *parent = nullptr);

	// The service that defines the device. The pointer is owned by the backend producer.
	VeQItem *serviceItem() const;

Q_SIGNALS:
	void serviceItemChanged();

protected:
	bool keepsServiceTypeWithoutUid() const override;
	bool hasDirectServiceUid() const override;

private:
	void setServiceItem(VeQItem *serviceItem);
	void serviceChildAdded(VeQItem *child);
	void setDeviceInstanceFromService(int deviceInstance);
	void serviceChildAboutToBeRemoved(VeQItem *child);
	void clearServiceItem();
	void refreshName();
	void initializeFromServiceUid();
	void updateWatcher();
	void applyWatchedServiceUid();
	void stopWatcher();

	QPointer<VeQItem> m_serviceItem;
	QPointer<VeQItem> m_customNameItem;
	QPointer<VeQItem> m_productNameItem;
	DeviceWatcher *m_watcher = nullptr;
	QString m_watchedServiceType;
	int m_watchedDeviceInstance = -1;
	int m_fluidType = -1;
	bool m_serviceUidFromWatcher = false;
	bool m_serviceUidSetDirectly = false;
	bool m_hasServiceItem = false;
	bool m_updatingFromService = false;
};


} /* VenusOS */
} /* Victron */

#endif // VICTRON_GUIV2_DEVICE_H

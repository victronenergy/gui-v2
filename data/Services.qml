/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

pragma Singleton

import QtQuick
import Victron.VenusOS

Item {
	id: root

	// These object properties provide an interface to the VenusOS backend service data. Note these
	// objects are loaded asynchronously, and are not valid until Services.ready = true. Any
	// code loaded by ApplicationContent and its children do not need to worry about this, because
	// Main.qml does not load ApplicationContent until Global.appDataReady=true, which includes
	// Services.ready=true. However, code loaded elsewhere (e.g. Main.qml, Global.qml) must check
	// ready before accessing these objects.
	readonly property AcInputs acInputs: acInputsLoader.item
	readonly property DcInputs dcInputs: dcInputsLoader.item
	readonly property EnvironmentInputs environment: environmentLoader.item
	readonly property EvChargers evChargers: evchargerLoader.item
	readonly property ExtensionManager extensionManager: extensionManagerLoader.item
	readonly property Generators generators: generatorsLoader.item
	readonly property InstallerInformation installerInformation: installerInformationLoader.item
	readonly property InverterChargers inverterChargers: inverterChargersLoader.item
	readonly property IOChannels ioChannels: ioChannelsLoader.item
	readonly property Notifications notifications: notificationsLoader.item
	readonly property SolarInputs solar: solarLoader.item
	readonly property System system: systemLoader.item
	readonly property SystemSettings settings: settingsLoader.item
	readonly property Tanks tanks: tanksLoader.item
	readonly property VenusPlatform platform: platformLoader.item
	readonly property Vrm vrm: vrmLoader.item

	// True when all service data is available.
	readonly property bool ready: BackendConnection.ready
			&& _servicesLoaded
			&& (BackendConnection.type !== BackendConnection.MockSource || mockSetupLoader.mockLoaded)
			&& !!RuntimeDeviceModel // ensure singleton is created

	// True if the UI needs to be reloaded due to a system service coming back online.
	readonly property bool needsReload: systemServiceConnections.needsReload
			&& systemServiceConnections.servicesOnline

	readonly property bool _servicesLoaded: settingsLoader.status === Loader.Ready
			&& systemLoader.status === Loader.Ready
			&& acInputsLoader.status === Loader.Ready
			&& dcInputsLoader.status === Loader.Ready
			&& environmentLoader.status === Loader.Ready
			&& evchargerLoader.status === Loader.Ready
			&& extensionManagerLoader.status === Loader.Ready
			&& generatorsLoader.status === Loader.Ready
			&& installerInformationLoader.status === Loader.Ready
			&& inverterChargersLoader.status === Loader.Ready
			&& ioChannelsLoader.status === Loader.Ready
			&& notificationsLoader.status === Loader.Ready
			&& solarLoader.status === Loader.Ready
			&& tanksLoader.status === Loader.Ready
			&& platformLoader.status === Loader.Ready
			&& vrmLoader.status === Loader.Ready

	function _checkLoaderStatus(status, name) {
		if (status === Loader.Error) {
			console.warn("Failed to load '%1' service data!".arg(name))
		}
	}

	onReadyChanged: {
		if (ready) {
			console.info("Services: app data loading complete")
		} else {
			console.warn("Services: app data not ready!")
		}
	}

	// Do not load these objects until the backend has been ready. Creating
	// them sets item uids, and that crashes if the D-Bus connection was not opened.
	Loader {
		id: settingsLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: SystemSettings {}
		onStatusChanged: root._checkLoaderStatus(status, "settings")
	}
	Loader {
		id: systemLoader
		active: BackendConnection.readyLatched
				&& settingsLoader.status === Loader.Ready
		asynchronous: true
		sourceComponent: System { settingsServiceUid: settingsLoader.item.serviceUid }
		onStatusChanged: root._checkLoaderStatus(status, "system")
	}
	Loader {
		id: acInputsLoader
		asynchronous: true
		active: BackendConnection.readyLatched
				&& systemLoader.status === Loader.Ready
				&& settingsLoader.status === Loader.Ready
		sourceComponent: AcInputs {
			systemServiceUid: systemLoader.item.serviceUid
			settingsServiceUid: settingsLoader.item.serviceUid
		}
		onStatusChanged: root._checkLoaderStatus(status, "acInputs")
	}
	Loader {
		id: dcInputsLoader
		active: BackendConnection.readyLatched
				&& settingsLoader.status === Loader.Ready
		asynchronous: true
		sourceComponent: DcInputs { settingsServiceUid: settingsLoader.item.serviceUid }
		onStatusChanged: root._checkLoaderStatus(status, "dcInputs")
	}
	Loader {
		id: environmentLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: EnvironmentInputs {}
		onStatusChanged: root._checkLoaderStatus(status, "environment")
	}
	Loader {
		id: evchargerLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: EvChargers {}
		onStatusChanged: root._checkLoaderStatus(status, "evcharger")
	}
	Loader {
		id: extensionManagerLoader
		// ExtensionManager reads values of the settings and platform services.
		active: BackendConnection.readyLatched
				&& settingsLoader.status === Loader.Ready
				&& platformLoader.status === Loader.Ready
		asynchronous: true
		sourceComponent: ExtensionManager {}
		onStatusChanged: root._checkLoaderStatus(status, "extensionManager")
	}
	Loader {
		id: generatorsLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: Generators {}
		onStatusChanged: root._checkLoaderStatus(status, "generators")
	}
	Loader {
		id: installerInformationLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: InstallerInformation {}
		onStatusChanged: root._checkLoaderStatus(status, "installerInformation")
	}
	Loader {
		id: inverterChargersLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: InverterChargers {}
		onStatusChanged: root._checkLoaderStatus(status, "inverterChargers")
	}
	Loader {
		id: ioChannelsLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: IOChannels {}
		onStatusChanged: root._checkLoaderStatus(status, "ioChannels")
	}
	Loader {
		id: notificationsLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: Notifications {}
		onStatusChanged: root._checkLoaderStatus(status, "notifications")
	}
	Loader {
		id: solarLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: SolarInputs {}
		onStatusChanged: root._checkLoaderStatus(status, "solar")
	}
	Loader {
		id: tanksLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: Tanks {}
		onStatusChanged: root._checkLoaderStatus(status, "tanks")
	}
	Loader {
		id: vrmLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: Vrm {}
		onStatusChanged: root._checkLoaderStatus(status, "vrm")
	}
	Loader {
		id: platformLoader
		active: BackendConnection.readyLatched
		asynchronous: true
		sourceComponent: VenusPlatform {}
		onStatusChanged: root._checkLoaderStatus(status, "platform")
	}

	Loader {
		property bool mockLoaded

		id: mockSetupLoader
		active: BackendConnection.type === BackendConnection.MockSource && root._servicesLoaded
		asynchronous: true

		// Load by url to avoid importing Victron.Mock module for non-mock backends.
		// Note this means filesystem deployments on GX will not load a user-edited MockSetup.qml.
		source: "qrc:/qt/qml/Victron/Mock/data/mock/MockSetup.qml"
		onStatusChanged: {
			if (status === Loader.Ready) {
				console.info("Services: mock setup loaded!")
				mockLoaded = true
			} else if (status === Loader.Error) {
				console.warn("Services: Unable to load mock setup")
			}
		}
	}

	// Detect when localsettings or venus-platform crashes and trigger a UI rebuild in those cases.
	Connections {
		id: systemServiceConnections

		readonly property bool servicesOnline: SystemServiceListener.settingsOnline
				&& SystemServiceListener.platformOnline
		property bool needsReload
		property var toastId: null

		target: SystemServiceListener

		function onSettingsOnlineChanged() {
			if (BackendConnection.ready && !SystemServiceListener.settingsOnline) {
				console.info("Main: settings service is now unavailable!")
				if (!systemServiceConnections.needsReload) {
					systemServiceConnections.needsReload = true
					//% "Warning: detected localsettings service offline; reloading UI when it becomes available again..."
					systemServiceConnections.toastId = Global.showToastNotification(VenusOS.Notification_Warning, qsTrId("main_system_service_settings_offline_warning"))
				}
			}

			if (SystemServiceListener.settingsOnline) {
				console.info("Main: settings service is available again")
				if (SystemServiceListener.platformOnline && systemServiceConnections.needsReload) {
					console.info("Main: all required services are available, reloading UI")
					systemServiceConnections.needsReload = false
					ToastModel.requestDismiss(systemServiceConnections.toastId)
					systemServiceConnections.toastId = null
				}
			}
		}
		function onPlatformOnlineChanged() {
			if (BackendConnection.ready && !SystemServiceListener.platformOnline) {
				console.info("Main: platform service is now unavailable!")
				if (!systemServiceConnections.needsReload) {
					systemServiceConnections.needsReload = true
					//% "Warning: detected venus-platform service offline; reloading UI when it becomes available again..."
					systemServiceConnections.toastId = Global.showToastNotification(VenusOS.Notification_Warning, qsTrId("main_system_service_platform_offline_warning"))
				}
			}

			if (SystemServiceListener.platformOnline) {
				console.info("Main: platform service is available again")
				if (SystemServiceListener.settingsOnline && systemServiceConnections.needsReload) {
					console.info("Main: all required services are available, reloading UI")
					systemServiceConnections.needsReload = false
					ToastModel.requestDismiss(systemServiceConnections.toastId)
					systemServiceConnections.toastId = null
				}
			}
		}
	}
}

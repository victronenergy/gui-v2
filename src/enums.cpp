/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#include "enums.h"
#include <QLocale>

namespace Victron {
namespace VenusOS {

Enums::Enums(QObject *parent)
	: QObject(parent)
{
}

Enums::~Enums()
{
}

QString Enums::statusText_off() const
{
	//: An "off" state
	//% "Off"
	return qtTrId("status_text_off");
}

QString Enums::statusText_unknown() const
{
	//% "Unknown status"
	return qtTrId("status_text_unknown");
}

QString Enums::extensionManager_errorToText(int error) const
{
	switch (error) {
	case ExtensionManager_Error_None:
		return QString();
	case ExtensionManager_Error_Busy:
		//% "Another file is being received. Try again later."
		return qtTrId("extensionmanager_error_busy");
	case ExtensionManager_Error_InvalidState:
		//% "This cannot be done now."
		return qtTrId("extensionmanager_error_invalid_state");
	case ExtensionManager_Error_InvalidValue:
	case ExtensionManager_Error_InvalidRequest:
	case ExtensionManager_Error_RequestTooLarge:
	case ExtensionManager_Error_SessionMismatch:
	case ExtensionManager_Error_UnsupportedCommand:
	case ExtensionManager_Error_UnknownAction:
	case ExtensionManager_Error_InvalidParameters:
		//% "The request was refused."
		return qtTrId("extensionmanager_error_request_refused");
	case ExtensionManager_Error_ActionUnavailable:
		//% "Apps cannot be added or updated now."
		return qtTrId("extensionmanager_error_action_unavailable");
	case ExtensionManager_Error_Expired:
		//% "Timed out. Try again."
		return qtTrId("extensionmanager_error_expired");
	case ExtensionManager_Error_IncompleteBody:
		//% "The upload stopped before the whole file arrived. Try again."
		return qtTrId("extensionmanager_error_incomplete_body");
	case ExtensionManager_Error_InvalidArchive:
	case ExtensionManager_Error_UnsafeStructure:
	case ExtensionManager_Error_ChecksumCatalogueMissing:
	case ExtensionManager_Error_ChecksumCatalogueInvalid:
	case ExtensionManager_Error_ChecksumCoverageInvalid:
	case ExtensionManager_Error_ChecksumMismatch:
		//% "The app file could not be read or verified. Get the file again, or contact its publisher."
		return qtTrId("extensionmanager_error_file_check_failed");
	case ExtensionManager_Error_ManifestMissing:
	case ExtensionManager_Error_ManifestInvalid:
	case ExtensionManager_Error_ComponentMissing:
	case ExtensionManager_Error_ComponentInvalid:
		//% "This is not a valid app file."
		return qtTrId("extensionmanager_error_invalid_app");
	case ExtensionManager_Error_UnsupportedSchemaVersion:
		//% "This app file needs a newer version of Venus OS."
		return qtTrId("extensionmanager_error_unsupported_schema_version");
	case ExtensionManager_Error_UnknownComponent:
		//% "This kind of file cannot be added."
		return qtTrId("extensionmanager_error_unknown_component");
	case ExtensionManager_Error_UnknownFileType:
		//% "This is not an app file. An app file ends in .gx-app or .gx-partner-pack."
		return qtTrId("extensionmanager_error_unknown_file_type");
	case ExtensionManager_Error_AlreadyInstalled:
		//% "This app is already installed. To update it, open it in the list of apps."
		return qtTrId("extensionmanager_error_already_installed");
	case ExtensionManager_Error_NameMismatch:
		//% "The file is a different app."
		return qtTrId("extensionmanager_error_name_mismatch");
	case ExtensionManager_Error_SameVersion:
		//% "This version is already installed."
		return qtTrId("extensionmanager_error_same_version");
	case ExtensionManager_Error_OlderVersion:
		//% "The file has an older version than the one installed."
		return qtTrId("extensionmanager_error_older_version");
	case ExtensionManager_Error_NotFound:
		//% "The app is not installed."
		return qtTrId("extensionmanager_error_not_found");
	case ExtensionManager_Error_Corrupt:
		//% "The installed app could not be read. Remove it, then add it again."
		return qtTrId("extensionmanager_error_corrupt");
	case ExtensionManager_Error_VenusOsTooOld:
		//% "This app needs a newer version of Venus OS."
		return qtTrId("extensionmanager_error_venus_os_too_old");
	case ExtensionManager_Error_NoStorage:
		//% "No storage for apps is available."
		return qtTrId("extensionmanager_error_no_storage");
	case ExtensionManager_Error_NoSettings:
		//% "The settings service is not running."
		return qtTrId("extensionmanager_error_no_settings");
	case ExtensionManager_Error_UnsupportedFilesystem:
		//% "The storage for apps has an unsupported file system."
		return qtTrId("extensionmanager_error_unsupported_filesystem");
	case ExtensionManager_Error_SafeMode:
		//% "Apps cannot be added or updated in safe mode."
		return qtTrId("extensionmanager_error_safe_mode");
	case ExtensionManager_Error_ChangeInProgress:
		//% "The app is already being changed."
		return qtTrId("extensionmanager_error_change_in_progress");
	case ExtensionManager_Error_SetupFailed:
		//% "The app could not be set up, so nothing was changed."
		return qtTrId("extensionmanager_error_setup_failed");
	case ExtensionManager_Error_NoSpace:
		//% "There is not enough storage space."
		return qtTrId("extensionmanager_error_no_space");
	case ExtensionManager_Error_IoError:
		//% "Reading or writing the storage failed."
		return qtTrId("extensionmanager_error_io_error");
	case ExtensionManager_Error_NotWritable:
		//% "The storage cannot be written to."
		return qtTrId("extensionmanager_error_not_writable");
	case ExtensionManager_Error_Internal:
		//% "An internal error occurred."
		return qtTrId("extensionmanager_error_internal");
	case ExtensionManager_Error_ServiceUnavailable:
		//% "The app manager is not running."
		return qtTrId("extensionmanager_error_service_unavailable");
	case ExtensionManager_Error_UnknownOutcome:
		//% "The app manager did not reply."
		return qtTrId("extensionmanager_error_unknown_outcome");
	default:
		return QString();
	}
}

QString Enums::battery_modeToText(Battery_Mode mode) const
{
	switch (mode) {
	case Battery_Mode_Idle:
		//: Battery mode
		//% "Idle"
		return qtTrId("battery_mode_idle");
	case Battery_Mode_Charging:
		//: Battery mode
		//% "Charging"
		return qtTrId("battery_mode_charging");
	case Battery_Mode_Discharging:
		//: Battery mode
		//% "Discharging"
		return qtTrId("battery_mode_discharging");
	default:
		return QString();
	}
}

Enums::Battery_Mode Enums::battery_modeFromPower(qreal power) const
{
	if (qIsNaN(power) || power == 0) {
		return Battery_Mode_Idle;
	} else if (power > 0) {
		return Battery_Mode_Charging;
	} else {
		return Battery_Mode_Discharging;
	}
}

QString Enums::battery_iconFromMode(Battery_Mode mode) const
{
	switch (mode) {
	case Battery_Mode_Charging:
		return "qrc:/images/icon_battery_charging_24.svg";
	case Battery_Mode_Discharging:
		return "qrc:/images/icon_battery_discharging_24.svg";
	default:
		return "qrc:/images/icon_battery_24.svg";
	}
}

QString Enums::battery_statusToText(Battery_Status status) const
{
	QStringList result;

	if (status & Battery_Status_Balanced) {
		//% "Balanced"
		result << qtTrId("battery_status_balanced");
	}
	if (status & Battery_Status_Imbalance) {
		//% "Imbalance"
		result << qtTrId("battery_status_imbalance");
	}
	if (status & Battery_Status_Balancing) {
		//% "Balancing"
		result << qtTrId("battery_status_balancing");
	}
	if (status & Battery_Status_Overvoltage) {
		//% "Overvoltage"
		result << qtTrId("battery_status_overvoltage");
	}
	if (status & Battery_Status_Undervoltage) {
		//% "Undervoltage"
		result << qtTrId("battery_status_undervoltage");
	}
	if (status & Battery_Status_Low_Temperature_ATC) {
		//% "Low Temperature (ATC)"
		result << qtTrId("battery_status_low_temperature_atc");
	}
	if (status & Battery_Status_High_Temperature_ATC) {
		//% "High Temperature (ATC)"
		result << qtTrId("battery_status_high_temperature_atc");
	}
	if (status & Battery_Status_Cell_Error) {
		//% "Cell Error"
		result << qtTrId("battery_status_cell_error");
	}
	if (status & Battery_Status_High_Temperature_ATD) {
		//% "High Temperature (ATD)"
		result << qtTrId("battery_status_high_temperature_atd");
	}
	if (status & Battery_Status_High_Cell_Voltage) {
		//% "High Cell Voltage"
		result << qtTrId("battery_status_high_cell_voltage");
	}
	if (status & Battery_Status_Update_Failure) {
		//% "Update Failure"
		result << qtTrId("battery_status_update_failure");
	}
	if (status & Battery_Status_Charge_Overcurrent_Warning) {
		//% "Charge Overcurrent Warning"
		result << qtTrId("battery_status_charge_overcurrent_warning");
	}
	if (status & Battery_Status_Charge_Overcurrent_Alarm) {
		//% "Charge Overcurrent Alarm"
		result << qtTrId("battery_status_charge_overcurrent_alarm");
	}
	if (status & Battery_Status_Discharge_Overcurrent_Warning) {
		//% "Discharge Overcurrent Warning"
		result << qtTrId("battery_status_discharge_overcurrent_warning");
	}
	if (status & Battery_Status_Discharge_Overcurrent_Alarm) {
		//% "Discharge Overcurrent Alarm"
		result << qtTrId("battery_status_discharge_overcurrent_alarm");
	}
	if (status & Battery_Status_Low_Cell_Voltage) {
		//% "Low Cell Voltage"
		result << qtTrId("battery_status_low_cell_voltage");
	}
	if (status & Battery_Status_Low_Temperature_ATD) {
		//% "Low Temperature (ATD)"
		result << qtTrId("battery_status_low_temperature_atd");
	}

	return QLocale().createSeparatedList(result);
}

QString Enums::cardinalDirectionToShortText(CardinalDirection direction) const
{
	switch (direction) {
	case CardinalDirection_North:
		//: Abbreviation of "North" direction
		//% "N"
		return qtTrId("cardinalDirection_short_north");
	case CardinalDirection_South:
		//: Abbreviation of "South" direction
		//% "S"
		return qtTrId("cardinalDirection_short_south");
	case CardinalDirection_East:
		//: Abbreviation of "East" direction
		//% "E"
		return qtTrId("cardinalDirection_short_east");
	case CardinalDirection_West:
		//: Abbreviation of "West" direction
		//% "W"
		return qtTrId("cardinalDirection_short_west");
	}
	return QString();
}

Enums::DcMeter_Type Enums::dcMeter_type(const QString &serviceType, int monitorMode) const
{
	// These service types directly reflect the DC meter type, regardless of the /MonitorMode value.
	static const QHash<QString, DcMeter_Type> serviceTypes = {
		{ QStringLiteral("alternator"), DcMeter_Type_Alternator },
		{ QStringLiteral("dcsystem"), DcMeter_Type_DcSystem },
		{ QStringLiteral("fuelcell"), DcMeter_Type_FuelCell },
		{ QStringLiteral("dcgenset"), DcMeter_Type_Genset },
		{ QStringLiteral("motordrive"), DcMeter_Type_ElectricDrive },
		{ QStringLiteral("solarcharger"), DcMeter_Type_SolarCharger },
	};
	if (const auto it = serviceTypes.find(serviceType); it != serviceTypes.end()) {
		return it.value();
	}

	// For dcload and dcsource services, the /MonitorMode indicates the type of DC load/source.
	if (serviceType == "dcsource") {
		switch (monitorMode) {
		case MonitorMode_DcSource_Generic: return DcMeter_Type_GenericSource;
		case MonitorMode_DcSource_AcCharger: return DcMeter_Type_AcCharger;
		case MonitorMode_DcSource_DcCharger: return DcMeter_Type_DcCharger;
		case MonitorMode_DcSource_WaterGenerator: return DcMeter_Type_WaterGenerator;
		case MonitorMode_DcSource_ShaftGenerator: return DcMeter_Type_ShaftGenerator;
		case MonitorMode_DcSource_WindCharger: return DcMeter_Type_WindCharger;
		default: return DcMeter_Type_GenericSource;
		}
	} else if (serviceType == "dcload") {
		switch (monitorMode) {
		case MonitorMode_DcLoad_Generic: return DcMeter_Type_GenericLoad;
		case MonitorMode_DcLoad_Fridge: return DcMeter_Type_Fridge;
		case MonitorMode_DcLoad_WaterPump: return DcMeter_Type_WaterPump;
		case MonitorMode_DcLoad_BilgePump: return DcMeter_Type_BilgePump;
		case MonitorMode_DcLoad_Inverter: return DcMeter_Type_Inverter;
		case MonitorMode_DcLoad_WaterHeater: return DcMeter_Type_WaterHeater;
		default: return DcMeter_Type_GenericLoad;
		}
	} else {
		return DcMeter_Type_GenericMeter;
	}
}

QString Enums::dcMeter_typeToText(DcMeter_Type type) const
{
	switch (type) {
	case DcMeter_Type_AcCharger:
		//% "AC charger"
		return qtTrId("dcMeter_ac_charger");
	case DcMeter_Type_Alternator:
		//% "Alternator"
		return qtTrId("dcMeter_alternator");
	case DcMeter_Type_BilgePump:
		//% "Bilge pump"
		return qtTrId("dcMeter_bilge_pump");
	case DcMeter_Type_DcCharger:
		//% "DC/DC charger"
		return qtTrId("dcMeter_dccharger");
	case DcMeter_Type_DcSystem:
		//% "DC system"
		return qtTrId("dcMeter_dc_system");
	case DcMeter_Type_ElectricDrive:
		//% "Electric drive"
		return qtTrId("dcMeter_electric_drive");
	case DcMeter_Type_Fridge:
		//% "Fridge"
		return qtTrId("dcMeter_fridge");
	case DcMeter_Type_FuelCell:
		//% "Fuel cell"
		return qtTrId("dcMeter_fuelcell");
	case DcMeter_Type_GenericLoad:
		//% "Generic load"
		return qtTrId("dcMeter_generic_load");
	case DcMeter_Type_GenericMeter:
		//% "Generic meter"
		return qtTrId("dcMeter_generic_meter");
	case DcMeter_Type_GenericSource:
		//% "Generic source"
		return qtTrId("dcMeter_generic_source");
	case DcMeter_Type_Genset:
		//% "DC genset"
		return qtTrId("dcMeter_dc_genset");
	case DcMeter_Type_Inverter:
		//% "Inverter"
		return qtTrId("dcMeter_inverter");
	case DcMeter_Type_ShaftGenerator:
		//% "Shaft generator"
		return qtTrId("dcMeter_shaft_generator");
	case DcMeter_Type_SolarCharger:
		//% "Solar charger"
		return qtTrId("dcMeter_solar_charger");
	case DcMeter_Type_WaterGenerator:
		//% "Water generator"
		return qtTrId("dcMeter_water_generator");
	case DcMeter_Type_WaterHeater:
		//% "Water heater"
		return qtTrId("dcMeter_water_heater");
	case DcMeter_Type_WaterPump:
		//% "Water pump"
		return qtTrId("dcMeter_water_pump");
	case DcMeter_Type_WindCharger:
		//% "Wind charger"
		return qtTrId("dcMeter_wind_charger");
	}
	return QString();
}

QString Enums::dcMeter_iconForType(DcMeter_Type type) const
{
	switch (type) {
	case DcMeter_Type_Alternator:
		return "qrc:/images/alternator.svg";
	case DcMeter_Type_Genset:
		return "qrc:/images/generator.svg";
	case DcMeter_Type_WindCharger:
		return "qrc:/images/wind.svg";
	default:
		return "qrc:/images/icon_dc_24.svg";
	}
}

QString Enums::dcMeter_iconForMultipleTypes() const
{
	return "qrc:/images/icon_dc_24.svg";
}

QString Enums::digitalInput_typeToText(DigitalInput_Type type) const
{
	switch (type) {
	case DigitalInput_Type_Disabled:
		//% "Disabled"
		return qtTrId("digitalinputs_type_disabled");
	case DigitalInput_Type_PulseMeter:
		//% "Pulse meter"
		return qtTrId("digitalinputs_type_pulsemeter");
	case DigitalInput_Type_DoorAlarm:
		//% "Door alarm"
		return qtTrId("digitalinputs_type_dooralarm");
	case DigitalInput_Type_BilgePump:
		//% "Bilge pump"
		return qtTrId("digitalinputs_type_bilgepump");
	case DigitalInput_Type_BilgeAlarm:
		//% "Bilge alarm"
		return qtTrId("digitalinputs_type_bilgealarm");
	case DigitalInput_Type_BurglarAlarm:
		//% "Burglar alarm"
		return qtTrId("digitalinputs_type_burglaralarm");
	case DigitalInput_Type_SmokeAlarm:
		//% "Smoke alarm"
		return qtTrId("digitalinputs_type_smokealarm");
	case DigitalInput_Type_FireAlarm:
		//% "Fire alarm"
		return qtTrId("digitalinputs_type_firealarm");
	case DigitalInput_Type_CO2Alarm:
		//% "CO2 alarm"
		return qtTrId("digitalinputs_type_co2alarm");
	case DigitalInput_Type_Generator:
		//% "Generator"
		return qtTrId("digitalinputs_type_generator");
	case DigitalInput_Type_TouchInputControl:
		//% "Touch input control"
		return qtTrId("digitalinputs_touch_input_control");
	case DigitalInput_Type_SurgeProtectionAlarm:
		//% "Surge protection alarm"
		return qtTrId("digitalinputs_type_surge_protection_alarm");
	default:
		return QString();
	}
}

QString Enums::digitalInput_stateToText(DigitalInput_State state) const
{
	switch (state) {
	case DigitalInput_State_Low:
		//: Digital input state
		//% "Low"
		return qtTrId("digitalinputs_state_low");
	case DigitalInput_State_High:
		//: Digital input state
		//% "High"
		return qtTrId("digitalinputs_state_high");
	case DigitalInput_State_Off:
		return statusText_off();
	case DigitalInput_State_On:
		//: Digital input state
		//% "On"
		return qtTrId("digitalinputs_state_on");
	case DigitalInput_State_No:
		//: Digital input state
		//% "No"
		return qtTrId("digitalinputs_state_no");
	case DigitalInput_State_Yes:
		//: Digital input state
		//% "Yes"
		return qtTrId("digitalinputs_state_yes");
	case DigitalInput_State_Open:
		//: Digital input open
		//% "Open"
		return qtTrId("digitalinputs_state_open");
	case DigitalInput_State_Closed:
		//: Digital input state
		//% "Closed"
		return qtTrId("digitalinputs_state_closed");
	case DigitalInput_State_OK:
		//: Digital input state
		//% "OK"
		return qtTrId("digitalinputs_state_ok");
	case DigitalInput_State_Alarm:
		//: Digital input state
		//% "Alarm"
		return qtTrId("digitalinputs_state_alarm");
	case DigitalInput_State_Running:
		//: Digital input state
		//% "Running"
		return qtTrId("digitalinputs_state_running");
	case DigitalInput_State_Stopped:
		//: Digital input state
		//% "Stopped"
		return qtTrId("digitalinputs_state_stopped");
	default:
		return QString();
	}
}

QString Enums::inverter_stateToText(System_State state) const
{
	// For inverter services (vedirect inverters & Inverter RS), a subset of the generic system
	// state enum values is supported.
	switch (state) {
	case System_State_Off:
	case System_State_LowPower:
	case System_State_FaultCondition:
	case System_State_Inverting:
		return system_stateToText(state);
	default:
		return QString();
	}
}

QString Enums::pvInverter_statusCodeToText(PvInverter_StatusCode statusCode) const
{
	switch (statusCode) {
	case PvInverter_StatusCode_Startup0:
	case PvInverter_StatusCode_Startup1:
	case PvInverter_StatusCode_Startup2:
	case PvInverter_StatusCode_Startup3:
	case PvInverter_StatusCode_Startup4:
	case PvInverter_StatusCode_Startup5:
	case PvInverter_StatusCode_Startup6:
		//: PV inverter status code. %1 = the startup status number
		//% "Startup (%1)"
		return qtTrId("pvinverter_statusCode_startup").arg(statusCode);
	case PvInverter_StatusCode_Running:
		//: PV inverter status code
		//% "Running"
		return qtTrId("pvinverter_statusCode_running");
	case PvInverter_StatusCode_Standby:
		//: PV inverter status code
		//% "Standby"
		return qtTrId("pvinverter_statusCode_standby");
	case PvInverter_StatusCode_BootLoading:
		//: PV inverter status code
		//% "Boot loading"
		return qtTrId("pvinverters_statusCode_boot_loading");
	case PvInverter_StatusCode_Error:
		//: PV inverter status code
		//% "Error"
		return qtTrId("pvinverter_statusCode_error");
	case PvInverter_StatusCode_RunningMPPT:
		//: PV inverter status code
		//% "Running (MPPT)"
		return qtTrId("pvinverter_statusCode_running_mppt");
	case PvInverter_StatusCode_RunningThrottled:
		//: PV inverter status code
		//% "Running (Throttled)"
		return qtTrId("pvinverter_running_throttled");
	default:
		return QString();
	}
}

QString Enums::solarCharger_stateToText(SolarCharger_State state) const
{
	switch (state) {
	case SolarCharger_State_Off:
		return statusText_off();
	case SolarCharger_State_Fault:
		//% "Fault"
		return qtTrId("solarchargers_state_fault");
	case SolarCharger_State_Bulk:
		//% "Bulk"
		return qtTrId("solarchargers_state_bulk");
	case SolarCharger_State_Absorption:
		//% "Absorption"
		return qtTrId("solarchargers_state_absorption");
	case SolarCharger_State_Float:
		//% "Float"
		return qtTrId("solarchargers_state_float");
	case SolarCharger_State_Storage:
		//% "Storage"
		return qtTrId("solarchargers_state_storage");
	case SolarCharger_State_Equalize:
		//% "Equalise"
		return qtTrId("solarchargers_state_equalize");
	case SolarCharger_State_ExternalControl:
		//% "External control"
		return qtTrId("solarchargers_state_external_control");
	default:
		return QString();
	}
}

QString Enums::switch_deviceStateToText(Switch_DeviceState value) const
{
	switch (value) {
	case Switch_DeviceState_Connected:
		//% "Running"
		return qtTrId("switch_state_running");
	case Switch_DeviceState_Over_Temperature:
		//% "Over temperature"
		return qtTrId("switch_state_over_temperature");
	case Switch_DeviceState_Temperature_Warning:
		//% "Temperature warning"
		return qtTrId("switch_state_temperature_warning");
	case Switch_DeviceState_Channel_Fault:
		//% "Channel Fault"
		return qtTrId("switch_state_channel_fault");
	case Switch_DeviceState_Channel_Tripped:
		//% "Channel Tripped"
		return qtTrId("switch_state_channel_tripped");
	case Switch_DeviceState_Under_Voltage:
		//% "Under voltage"
		return qtTrId("switch_state_under_voltage");
	default:
		return QString::number(static_cast<int>(value));
	}
}

QString Enums::genericInput_typeToText(GenericInput_Type value) const
{
	switch (value) {
	case GenericInput_Type_Discrete:
		//% "Discrete value indicator"
		return qtTrId("generic_input_discrete");
	case GenericInput_Type_UnrangedValue:
		//% "Value indicator (unranged)"
		return qtTrId("generic_input_value_unranged");
	case GenericInput_Type_RangedValue:
		//% "Value indicator (ranged)"
		return qtTrId("generic_input_value_ranged");
	case GenericInput_Type_Temperature:
		//% "Temperature indicator"
		return qtTrId("generic_input_temperature");
	}
	return QString();
}

QString Enums::genericInput_statusToText(GenericInput_Status value) const
{
	switch (value) {
	case GenericInput_Status_On:
		//% "On"
		return qtTrId("generic_input_status_on");
	case GenericInput_Status_Fault:
		//% "Fault"
		return qtTrId("generic_input_status_fault");
	case GenericInput_Status_SensorBatteryLow:
		//% "Sensor battery low"
		return qtTrId("generic_input_status_sensor_battery_low");
	}

	return statusText_unknown();
}

QString Enums::switchableOutput_typeToText(SwitchableOutput_Type value, const QString &channelId) const
{
	switch (value) {
	case SwitchableOutput_Type_Momentary:
		//% "Momentary"
		return qtTrId("switchable_output_momentary");
	case SwitchableOutput_Type_Toggle:
		//% "Toggle"
		return qtTrId("switchable_output_toggle");
	case SwitchableOutput_Type_Dimmable:
		//% "Dimmable"
		return qtTrId("switchable_output_dimmable");
	case SwitchableOutput_Type_TemperatureSetpoint:
		//% "Temperature setpoint"
		return qtTrId("switchable_output_temperature_setpoint");
	case SwitchableOutput_Type_SteppedSwitch:
		//% "Stepped switch"
		return qtTrId("switchable_output_Stepped_Switch");
	case SwitchableOutput_Type_Slave:
		//% "Slave of %1"
		if (channelId.length() > 0) {
			return qtTrId("switchable_output_slave_of").arg(channelId);
		} else {
			//% "Slave"
			return qtTrId("switchable_output_slave");
		}
	case SwitchableOutput_Type_Dropdown:
		//% "Dropdown"
		return qtTrId("switchable_output_dropdown");
	case SwitchableOutput_Type_BasicSlider:
		//% "Basic slider"
		return qtTrId("switchable_output_basic_slider");
	case SwitchableOutput_Type_NumericInput:
		//% "Numeric input"
		return qtTrId("switchable_output_numeric_input");
	case SwitchableOutput_Type_ThreeStateSwitch:
		//% "Three-state switch"
		return qtTrId("switchable_output_three_state_switch");
	case SwitchableOutput_Type_BilgePump:
		//% "Bilge pump"
		return qtTrId("switchable_output_bilge_pump");
	case SwitchableOutput_Type_ColorDimmerRgb:
		//% "RGB colour wheel"
		return qtTrId("switchable_output_rgb_color_wheel");
	case SwitchableOutput_Type_ColorDimmerCct:
		//: Correlated Color Temperature color wheel
		//% "CCT colour wheel"
		return qtTrId("switchable_output_cct_color_wheel");
	case SwitchableOutput_Type_ColorDimmerRgbW:
		//: RGB + white color wheel
		//% "RGB + W colour wheel"
		return qtTrId("switchable_output_rgbw_color_wheel");
	default:
		//% "Unsupported type: %1"
		return qtTrId("switchable_output_unsupported_type").arg(value);
	}
}

QString Enums::switchableOutput_functionToText(SwitchableOutput_Function value) const
{
	switch (value) {
	case SwitchableOutput_Function_Disabled:
		//% "Disabled"
		return qtTrId("switchable_output_function_disabled");
	case SwitchableOutput_Function_Alarm:
		//% "Alarm relay"
		return qtTrId("switchable_output_function_alarm");
	case SwitchableOutput_Function_GeneratorStartStop:
		//% "Genset start/stop"
		return qtTrId("switchable_output_function_generator_startstop");
	case SwitchableOutput_Function_Manual:
		//% "Manual"
		return qtTrId("switchable_output_function_manual");
	case SwitchableOutput_Function_Tank_Pump:
		//% "Tank pump"
		return qtTrId("switchable_output_function_tankpump");
	case SwitchableOutput_Function_Temperature:
		//% "Temperature"
		return qtTrId("switchable_output_function_temperature");
	case SwitchableOutput_Function_GensetHelperRelay:
		//% "Connected genset helper relay"
		return qtTrId("switchable_output_function_genset_helper");
	case SwitchableOutput_Function_OpportunityLoad:
		//% "Opportunity load"
		return qtTrId("switchable_output_function_opportunity_load");
	default:
		//% "Unsupported function: %1"
		return qtTrId("switchable_output_unsupported_function").arg(value);
	}
}

QString Enums::switchableOutput_statusToText(SwitchableOutput_Status value, SwitchableOutput_Type type) const
{
	// For bilge pumps, always display 'Running' when status includes 0x09.
	if (type == SwitchableOutput_Type_BilgePump) {
		if ((value & SwitchableOutput_Status_On) == SwitchableOutput_Status_On) {
			if (value & SwitchableOutput_Status_OverTemperature) {
				//% "Running, over temperature"
				return qtTrId("switchable_output_running_over_temperature");
			} else if (value & SwitchableOutput_Status_Disabled) {
				//% "Running, disabled"
				return qtTrId("switchable_output_running_disabled");
			} else {
				//% "Running"
				return qtTrId("switchable_output_running");
			}
		} else if (value == SwitchableOutput_Status_Disabled) {
			//% "Not running, disabled"
			return qtTrId("switchable_output_not_running_disabled");
		} else if (value == SwitchableOutput_Status_Off) {
			//% "Not running"
			return qtTrId("switchable_output_not_running");
		}
	}

	// For all types except for Bilge Pump, mask out the 'output on' value (0x09) if the device
	// has set a status even when the output is on. E.g. an output might be both 'on' and
	// 'over temperature' set, so a combined status of (0x09 | 0x04) = 0x0D = 13. In this case we
	// want to show 'over temperature' instead of just '13'.
	const int maskedValue = type == SwitchableOutput_Type_BilgePump ? value
			: (((value & SwitchableOutput_Status_On) == SwitchableOutput_Status_On)
				&& value != SwitchableOutput_Status_On) ? value & ~SwitchableOutput_Status_On
			: value;

	switch (maskedValue) {
	case SwitchableOutput_Status_Off:
		return statusText_off();
	case SwitchableOutput_Status_Powered:
		//% "Powered"
		return qtTrId("switchable_output_powered");
	case SwitchableOutput_Status_Tripped:
		//% "Tripped"
		return qtTrId("switchable_output_tripped");
	case SwitchableOutput_Status_OverTemperature:
		//% "Over temperature"
		return qtTrId("switchable_output_overtemperature");
	case SwitchableOutput_Status_OverTemperature_Tripped:
		//% "Over temp, tripped"
		return qtTrId("switchable_output_overtemperature_tripped");
	case SwitchableOutput_Status_OutputFault:
		//% "Fault"
		return qtTrId("switchable_output_fault");
	case SwitchableOutput_Status_On:
		//% "On"
		return qtTrId("switchable_output_on");
	case SwitchableOutput_Status_ShortFault:
		//% "Short"
		return qtTrId("switchable_output_short");
	case SwitchableOutput_Status_Disabled:
		//% "Disabled"
		return qtTrId("switchable_output_disabled");
	case SwitchableOutput_Status_Disabled_Tripped:
		//% "Disabled, tripped"
		return qtTrId("switchable_output_disabled_tripped");
	case SwitchableOutput_Status_Disabled_OverTemperature:
		//% "Disabled, over temp"
		return qtTrId("switchable_output_disabled_overtemperature");
	case SwitchableOutput_Status_Disabled_On:
		//% "Disabled but on"
		return qtTrId("switchable_output_disabled_on");
	case SwitchableOutput_Status_Bypassed:
		//% "Bypassed"
		return qtTrId("switchable_output_bypassed");
	case SwitchableOutput_Status_Bypassed_Tripped:
		//% "Bypassed, tripped"
		return qtTrId("switchable_output_bypassed_tripped");
	case SwitchableOutput_Status_Bypassed_OverTemperature:
		//% "Bypassed, over temp"
		return qtTrId("switchable_output_bypassed_overtemperature");
	case SwitchableOutput_Status_ExternalControl:
		//% "External control"
		return qtTrId("switchable_output_externalcontrol");
	case SwitchableOutput_Status_ExternalControl_Tripped:
		//% "External control, tripped"
		return qtTrId("switchable_output_externalcontrol_tripped");
	case SwitchableOutput_Status_ExternalControl_OverTemperature:
		//% "External control, over temp"
		return qtTrId("switchable_output_externalcontrol_overtemperature");
	default:
		if (maskedValue > 0) {
			qWarning() << "Unhandled switchable output status combination: " << value << " for type " << type;
		}
		break;
	}

	return statusText_unknown();
}

QString Enums::system_stateToText(System_State state) const
{
	switch (state) {
	case System_State_Off:
		return statusText_off();
	case System_State_LowPower:
		//% "AES mode"
		return qtTrId("system_state_aes_mode");
	case System_State_FaultCondition:
		//% "Fault condition"
		return qtTrId("system_state_faultcondition");
	case System_State_BulkCharging:
		//% "Bulk charging"
		return qtTrId("system_state_bulkcharging");
	case System_State_AbsorptionCharging:
		//% "Absorption charging"
		return qtTrId("system_state_absorptioncharging");
	case System_State_FloatCharging:
		//% "Float charging"
		return qtTrId("system_state_floatcharging");
	case System_State_StorageMode:
		//% "Storage mode"
		return qtTrId("system_state_storagemode");
	case System_State_EqualizationCharging:
		//% "Equalisation charging"
		return qtTrId("system_state_equalisationcharging");
	case System_State_PassThrough:
		//% "Pass-thru"
		return qtTrId("system_state_passthru");
	case System_State_Inverting:
		//% "Inverting"
		return qtTrId("system_state_inverting");
	case System_State_Assisting:
		//% "Assisting"
		return qtTrId("system_state_assisting");
	case System_State_PowerSupplyMode:
		//% "Power supply mode"
		return qtTrId("system_state_powersupplymode");
	case System_State_Sustain:
		//% "Sustain"
		return qtTrId("system_state_sustain");

	case System_State_Wakeup:
		//% "Wake up"
		return qtTrId("system_state_wakeup");
	case System_State_RepeatedAbsorption:
		//% "Repeated absorption"
		return qtTrId("system_state_repeatedabsorption");
	case System_State_AutoEqualize:
		//% "Auto equalise"
		return qtTrId("system_state_autoequalize");
	case System_State_BatterySafe:
		//% "Battery safe"
		return qtTrId("system_state_battery_safe");
	case System_State_LoadDetect:
		//% "Load detect"
		return qtTrId("system_state_loaddetect");
	case System_State_Blocked:
		//% "Blocked"
		return qtTrId("system_state_blocked");
	case System_State_Test:
		//% "Test"
		return qtTrId("system_state_test");
	case System_State_ExternalControl:
		//% "External control"
		return qtTrId("system_state_externalccontrol");

	case System_State_Discharging:
		//% "Discharging"
		return qtTrId("system_state_discharging");
	case System_State_SystemSustain:
		//% "Sustain"
		return qtTrId("system_state_system_sustain");
	case System_State_Recharge:
		//% "Recharge"
		return qtTrId("system_state_recharge");
	case System_State_ScheduledCharge:
		//% "Scheduled"
		return qtTrId("system_state_scheduledcharge");
	case System_State_DynamicESS:
		//% "Dynamic ESS"
		return qtTrId("system_state_dynamic_ess");
	default:
		return statusText_unknown();
	}
}

QString Enums::tank_fluidTypeToText(Tank_Type type) const
{
	switch (type) {
	case Tank_Type_Fuel:
		//% "Fuel"
		return qtTrId("tank_type_fuel");
	case Tank_Type_FreshWater:
		//% "Fresh water"
		return qtTrId("tank_type_fresh_water");
	case Tank_Type_WasteWater:
		//% "Waste water"
		return qtTrId("tank_type_waste_water");
	case Tank_Type_LiveWell:
		//% "Live well"
		return qtTrId("tank_type_live_well");
	case Tank_Type_Oil:
		//% "Oil"
		return qtTrId("tank_type_oil");
	case Tank_Type_BlackWater:
		//% "Black water"
		return qtTrId("tank_type_black_water");
	case Tank_Type_Gasoline:
		//% "Gasoline"
		return qtTrId("tank_type_gasoline");
	case Tank_Type_Diesel:
		//% "Diesel"
		return qtTrId("tank_type_diesel");
	case Tank_Type_LPG:
		//% "LPG"
		return qtTrId("tank_type_lpg");
	case Tank_Type_LNG:
		//% "LNG"
		return qtTrId("tank_type_lng");
	case Tank_Type_HydraulicOil:
		//% "Hydraulic oil"
		return qtTrId("tank_type_hydraulic_oil");
	case Tank_Type_RawWater:
		//% "Raw water"
		return qtTrId("tank_type_raw_water");
	default:
		return QString();
	}
}

QString Enums::temperature_typeToText(Temperature_DeviceType type) const
{
	switch (type) {
	case Temperature_DeviceType_Battery:
		//% "Battery"
		return qtTrId("temperature_type_battery");
	case Temperature_DeviceType_Fridge:
		//% "Fridge"
		return qtTrId("temperature_type_fridge");
	case Temperature_DeviceType_Generic:
		//% "Generic"
		return qtTrId("temperature_type_generic");
	case Temperature_DeviceType_Room:
		//% "Room"
		return qtTrId("temperature_type_room");
	case Temperature_DeviceType_Outdoor:
		//% "Outdoor"
		return qtTrId("temperature_type_outdoor");
	case Temperature_DeviceType_WaterHeater:
		//% "Water heater"
		return qtTrId("temperature_type_water_heater");
	case Temperature_DeviceType_Freezer:
		//% "Freezer"
		return qtTrId("temperature_type_freezer");
	}

	//: Unknown temperature type
	//% "Unknown"
	return qtTrId("temperature_type_unknown");
}

QString Enums::ioChannel_labelToText(const QString &label) const
{
	// Translate reserved label keywords at call time (not via a static map of qtTrId
	// results) so lupdate extracts them reliably and language changes take effect.
	if (label == QLatin1String("/low")) {
		//% "Low"
		return qtTrId("generic_input_label_low");
	}
	if (label == QLatin1String("/high")) {
		//% "High"
		return qtTrId("generic_input_label_high");
	}
	if (label == QLatin1String("/off")) {
		//% "Off"
		return qtTrId("generic_input_label_off");
	}
	if (label == QLatin1String("/on")) {
		//% "On"
		return qtTrId("generic_input_label_on");
	}
	if (label == QLatin1String("/no")) {
		//% "No"
		return qtTrId("generic_input_label_no");
	}
	if (label == QLatin1String("/yes")) {
		//% "Yes"
		return qtTrId("generic_input_label_yes");
	}
	if (label == QLatin1String("/open")) {
		//% "Open"
		return qtTrId("generic_input_label_open");
	}
	if (label == QLatin1String("/closed")) {
		//% "Closed"
		return qtTrId("generic_input_label_closed");
	}
	if (label == QLatin1String("/ok")) {
		//% "OK"
		return qtTrId("generic_input_label_ok");
	}
	if (label == QLatin1String("/alarm")) {
		//% "Alarm"
		return qtTrId("generic_input_label_alarm");
	}
	if (label == QLatin1String("/stopped")) {
		//% "Stopped"
		return qtTrId("generic_input_label_stopped");
	}
	if (label == QLatin1String("/running")) {
		//% "Running"
		return qtTrId("generic_input_label_running");
	}
	if (label == QLatin1String("/released")) {
		//% "Released"
		return qtTrId("generic_input_label_released");
	}
	if (label == QLatin1String("/pressed")) {
		//% "Pressed"
		return qtTrId("generic_input_label_pressed");
	}
	if (label == QLatin1String("/holding")) {
		//% "Holding"
		return qtTrId("generic_input_label_holding");
	}
	return label;
}

QString Enums::microgridModeToText(MicrogridMode mode, MicrogridExternalControl control) const
{
	switch (mode) {
	case MicrogridMode_HybridDroop:
		if (control == MicrogridExternalControl_Standalone) {
			//% "Hybrid droop"
			return qtTrId("microgrid_mode_hybrid_droop");
		} else {
			//% "EMS Control: Hybrid droop"
			return qtTrId("microgrid_mode_ems_hybrid_droop");
		}
	case MicrogridMode_GridFollowing:
		//% "EMS Control: Grid-following"
		return qtTrId("microgrid_mode_ems_grid_following");
	case MicrogridMode_GridForming:
		//% "EMS Control: Grid-forming"
		return qtTrId("microgrid_mode_ems_grid_forming");
	default:
		return QString();
	}
}

QString Enums::microgrid_errorToText(MicrogridError error) const
{
	switch (error) {
	case MicrogridError_NoError:
		//% "No error"
		return qtTrId("microgrid_error_none");
	case MicrogridError_OutOfSync:
		//% "Different fallback hybrid droop values in phase masters"
		return qtTrId("microgrid_error_hybrid_droop_values_out_of_sync");
	case MicrogridError_WriteFailed:
		//% "Hybrid droop parameter write failed"
		return qtTrId("microgrid_error_write_failed");
	case MicrogridError_FminGreaterThanFmax:
		//% "Parameter error Fmin > Fmax"
		return qtTrId("microgrid_error_param_fmin_greater_than_fmax");
	case MicrogridError_PminGreaterThanPmax:
		//% "Parameter error Pmin > Pmax"
		return qtTrId("microgrid_error_param_pmin_greater_than_pmaxv");
	case MicrogridError_UminGreaterThanUmax:
		//% "Parameter error Umin > Umax"
		return qtTrId("microgrid_error_param_umin_greater_than_umax");
	case MicrogridError_QminGreaterThanQmax:
		//% "Parameter error Qmin > Qmax"
		return qtTrId("microgrid_error_param_qmin_greater_than_qmax");
	case MicrogridError_Q0OutOfRange:
		//% "Parameter error Q0 out of range"
		return qtTrId("microgrid_error_param_q0_out_of_range");
	case MicrogridError_QMinOutOfRange:
		//% "Parameter error Qmin out of range"
		return qtTrId("microgrid_error_param_qmin_out_of_range");
	case MicrogridError_QMaxOutOfRange:
		//% "Parameter error Qmax out of range"
		return qtTrId("microgrid_error_param_qmax_out_of_range");
	case MicrogridError_UDroopOutOfRange:
		//% "Parameter error U0 out of range"
		return qtTrId("microgrid_error_param_u0_out_of_range");
	case MicrogridError_U0OutOfRange:
		//% "Parameter error U droop out of range"
		return qtTrId("microgrid_error_param_u_droop_out_of_range");
	case MicrogridError_P0OutOfRange:
		//% "Parameter error P0 out of range"
		return qtTrId("microgrid_error_param_p0_out_of_range");
	case MicrogridError_PMinOutOfRange:
		//% "Parameter error Pmin out of range"
		return qtTrId("microgrid_error_param_pmin_out_of_range");
	case MicrogridError_PMaxOutOfRange:
		//% "Parameter error Pmax out of range"
		return qtTrId("microgrid_error_param_pmax_out_of_range");
	case MicrogridError_F0OutOfRange:
		//% "Parameter error F0 out of range"
		return qtTrId("microgrid_error_param_f0_out_of_range");
	case MicrogridError_FDroopOutOfRange:
		//% "Parameter error freq droop out of range"
		return qtTrId("microgrid_error_param_freq_droop_out_of_range");
	case MicrogridError_PfFpMismatch:
		//% "Ve.Bus internal error PF vs FP data mismatch"
		return qtTrId("microgrid_error_pf_fp_mismatch");
	case MicrogridError_QuUqMismatch:
		//% "Ve.Bus internal error QU vs UQ data mismatch"
		return qtTrId("microgrid_error_qu_uq_mismatch");
	default:
		return qtTrId("common_words_unknown_status");
	}
}

QString Enums::weather_conditionToText(WeatherCondition condition) const
{
	switch (condition) {
	case WeatherCondition_Unknown:
		return QString();
	case WeatherCondition_ClearDay:
	case WeatherCondition_ClearNight:
		//% "Clear"
		return qtTrId("weather_clearday");
	case WeatherCondition_PartiallyCloudyDay:
	case WeatherCondition_PartiallyCloudyNight:
		//% "Partly cloudy"
		return qtTrId("weather_partlycloudy");
	case WeatherCondition_CloudyDay:
	case WeatherCondition_CloudyNight:
		//% "Cloudy"
		return qtTrId("weather_cloudy");
	case WeatherCondition_CloudsDay:
	case WeatherCondition_CloudsNight:
		//% "Overcast"
		return qtTrId("weather_overcast");
	case WeatherCondition_ShowerRainDay:
	case WeatherCondition_ShowerRainNight:
		//% "Showers"
		return qtTrId("weather_showers");
	case WeatherCondition_CloudyWithRainDay:
	case WeatherCondition_CloudyWithRainNight:
		//% "Rain"
		return qtTrId("weather_rain");
	case WeatherCondition_ThunderstormWithRainDay:
	case WeatherCondition_ThunderstormWithRainNight:
		//% "Thunderstorm"
		return qtTrId("weather_thunderstorm");
	case WeatherCondition_SnowDay:
	case WeatherCondition_SnowNight:
		//% "Snow"
		return qtTrId("weather_snow");
	case WeatherCondition_FogDay:
	case WeatherCondition_FogNight:
		//% "Fog"
		return qtTrId("weather_fog");
	}
	return QString();
}

QString Enums::weather_conditionToIcon(WeatherCondition condition) const
{
	switch (condition) {
	case WeatherCondition_Unknown:
		return QString();
	case WeatherCondition_ClearDay:
		return "qrc:/images/icon_weather_sunny_24.svg";
	case WeatherCondition_PartiallyCloudyDay:
		return "qrc:/images/icon_weather_partcloudy_24.svg";
	case WeatherCondition_CloudyDay:
		return "qrc:/images/icon_weather_cloudy_24.svg";
	case WeatherCondition_CloudsDay:
		return "qrc:/images/icon_weather_overcast_24.svg";
	case WeatherCondition_ShowerRainDay:
		return "qrc:/images/icon_weather_rain_24.svg";
	case WeatherCondition_CloudyWithRainDay:
		return "qrc:/images/icon_weather_rain_24.svg";
	case WeatherCondition_ThunderstormWithRainDay:
		return "qrc:/images/icon_weather_thunderstorm_24.svg";
	case WeatherCondition_SnowDay:
		return "qrc:/images/icon_weather_snow_24.svg";
	case WeatherCondition_FogDay:
		return "qrc:/images/icon_weather_mist_24.svg";
	case WeatherCondition_ClearNight:
		return "qrc:/images/icon_weather_clearnight_24.svg";
	case WeatherCondition_PartiallyCloudyNight:
		return "qrc:/images/icon_weather_partcloudynight_24.svg";
	case WeatherCondition_CloudyNight:
		return "qrc:/images/icon_weather_cloudy_24.svg";
	case WeatherCondition_CloudsNight:
		return "qrc:/images/icon_weather_overcast_24.svg";
	case WeatherCondition_ShowerRainNight:
		return "qrc:/images/icon_weather_rain_24.svg";
	case WeatherCondition_CloudyWithRainNight:
		return "qrc:/images/icon_weather_rain_24.svg";
	case WeatherCondition_ThunderstormWithRainNight:
		return "qrc:/images/icon_weather_thunderstorm_24.svg";
	case WeatherCondition_SnowNight:
		return "qrc:/images/icon_weather_snow_24.svg";
	case WeatherCondition_FogNight:
		return "qrc:/images/icon_weather_mist_24.svg";
	}
	return "qrc:/images/icon_weather_notavailable_24.svg";
}

QString Enums::dynamicEss_reactiveStrategyToText(int strategy) const
{
	switch (strategy) {
	case DynamicEss_ReactiveStrategy_ScheduledSelfConsume:
		//% "Self-consumption"
		return qtTrId("dess_strategy_scheduled_selfconsume");
	case DynamicEss_ReactiveStrategy_ScheduledChargeAllowGrid:
		//% "Charging from grid to target SOC"
		return qtTrId("dess_strategy_scheduled_charge_allow_grid");
	case DynamicEss_ReactiveStrategy_ScheduledChargeEnhanced:
		//% "Charging from solar to target SOC"
		return qtTrId("dess_strategy_scheduled_charge_enhanced");
	case DynamicEss_ReactiveStrategy_SelfConsumeAcceptCharge:
		//% "Self-consumption, storing solar surplus"
		return qtTrId("dess_strategy_selfconsume_accept_charge");
	case DynamicEss_ReactiveStrategy_IdleScheduledFeedIn:
		//% "Idle, feeding solar surplus into the grid"
		return qtTrId("dess_strategy_idle_scheduled_feedin");
	case DynamicEss_ReactiveStrategy_ScheduledDischarge:
		//% "Discharging to target SOC"
		return qtTrId("dess_strategy_scheduled_discharge");
	case DynamicEss_ReactiveStrategy_SelfConsumeAcceptDischarge:
		//% "Self-consumption, supplying loads"
		return qtTrId("dess_strategy_selfconsume_accept_discharge");
	case DynamicEss_ReactiveStrategy_IdleMaintainSurplus:
		//% "Idle, maintaining surplus"
		return qtTrId("dess_strategy_idle_maintain_surplus");
	case DynamicEss_ReactiveStrategy_IdleMaintainTargetSoc:
		//% "Idle, maintaining target SOC"
		return qtTrId("dess_strategy_idle_maintain_targetsoc");
	case DynamicEss_ReactiveStrategy_ScheduledChargeSmoothTransition:
		//% "Charging towards the next target SOC"
		return qtTrId("dess_strategy_scheduled_charge_smooth_transition");
	case DynamicEss_ReactiveStrategy_ScheduledChargeFeedIn:
		//% "Charging to target SOC, feeding in the rest"
		return qtTrId("dess_strategy_scheduled_charge_feedin");
	case DynamicEss_ReactiveStrategy_ScheduledChargeNoGrid:
		//% "Charging to target SOC without grid"
		return qtTrId("dess_strategy_scheduled_charge_no_grid");
	case DynamicEss_ReactiveStrategy_ScheduledMinimumDischarge:
		//% "Discharging at minimum rate"
		return qtTrId("dess_strategy_scheduled_minimum_discharge");
	case DynamicEss_ReactiveStrategy_SelfConsumeNoGrid:
		//% "Charging from solar only"
		return qtTrId("dess_strategy_selfconsume_no_grid");
	case DynamicEss_ReactiveStrategy_IdleNoOpportunity:
		//% "Idle, no way to reach target SOC"
		return qtTrId("dess_strategy_idle_no_opportunity");
	case DynamicEss_ReactiveStrategy_UnscheduledChargeCatchupTargetSoc:
		//% "Catching up to target SOC"
		return qtTrId("dess_strategy_unscheduled_charge_catchup_targetsoc");
	case DynamicEss_ReactiveStrategy_SelfConsumeIncreasedDischarge:
		//% "Self-consumption, increased discharge"
		return qtTrId("dess_strategy_selfconsume_increased_discharge");
	case DynamicEss_ReactiveStrategy_KeepBatteryCharged:
		//% "Keeping battery charged"
		return qtTrId("dess_strategy_keep_battery_charged");
	case DynamicEss_ReactiveStrategy_ScheduledDischargeSmoothTransition:
		//% "Discharging towards the next target SOC"
		return qtTrId("dess_strategy_scheduled_discharge_smooth_transition");
	case DynamicEss_ReactiveStrategy_SelfConsumeAcceptBelowTargetSoc:
		//% "Self-consumption, below target SOC allowed"
		return qtTrId("dess_strategy_selfconsume_accept_below_targetsoc");
	case DynamicEss_ReactiveStrategy_IdleNoDischargeOpportunity:
		//% "Idle, battery discharge to grid not allowed"
		return qtTrId("dess_strategy_idle_no_discharge_opportunity");
	case DynamicEss_ReactiveStrategy_ControlledDischargeEvcs:
		//% "Discharging to supply EV charging"
		return qtTrId("dess_strategy_controlled_discharge_evcs");
	case DynamicEss_ReactiveStrategy_ChargeToMinSoc:
		//% "Charging to minimum SOC"
		return qtTrId("dess_strategy_charge_to_minsoc");
	case DynamicEss_ReactiveStrategy_ErrorCode:
		//% "Paused because of an error"
		return qtTrId("dess_strategy_error_code");
	case DynamicEss_ReactiveStrategy_SelfConsumeInvalidTargetSoc:
		//% "Self-consumption, schedule has no valid target SOC"
		return qtTrId("dess_strategy_selfconsume_invalid_targetsoc");
	case DynamicEss_ReactiveStrategy_DessDisabled:
		//% "Dynamic ESS disabled"
		return qtTrId("dess_strategy_dess_disabled");
	case DynamicEss_ReactiveStrategy_SelfConsumeUnexpectedException:
		//% "Self-consumption after an internal error"
		return qtTrId("dess_strategy_selfconsume_unexpected_exception");
	case DynamicEss_ReactiveStrategy_SelfConsumeFaultyChargeRate:
		//% "Self-consumption, no charge rate available"
		return qtTrId("dess_strategy_selfconsume_faulty_chargerate");
	case DynamicEss_ReactiveStrategy_UnknownOperatingMode:
		//% "Unknown operating mode"
		return qtTrId("dess_strategy_unknown_operating_mode");
	case DynamicEss_ReactiveStrategy_EssLowSoc:
		//% "Battery below minimum SOC"
		return qtTrId("dess_strategy_ess_low_soc");
	case DynamicEss_ReactiveStrategy_SelfConsumeUnmappedState:
	case DynamicEss_ReactiveStrategy_SelfConsumeUnpredicted:
		//% "Self-consumption, unexpected situation"
		return qtTrId("dess_strategy_selfconsume_unexpected_situation");
	case DynamicEss_ReactiveStrategy_NoWindow:
		//% "Self-consumption, no schedule for now"
		return qtTrId("dess_strategy_no_window");
	default:
		//: %1 = the reactive strategy number reported by Dynamic ESS
		//% "Unknown (%1)"
		return qtTrId("dess_strategy_unknown").arg(strategy);
	}
}

QString Enums::dynamicEss_errorToText(DynamicEss_ErrorCode error) const
{
	switch (error) {
	case DynamicEss_ErrorCode_NoError:
		//% "No error"
		return qtTrId("dess_error_none");
	case DynamicEss_ErrorCode_NoEss:
		//% "No ESS device found"
		return qtTrId("dess_error_no_ess");
	case DynamicEss_ErrorCode_EssMode:
		//% "ESS mode not supported"
		return qtTrId("dess_error_ess_mode");
	case DynamicEss_ErrorCode_NoMatchingSchedule:
		//% "No schedule for the current time"
		return qtTrId("dess_error_no_matching_schedule");
	case DynamicEss_ErrorCode_SocLow:
		//% "Battery SOC or minimum SOC not available"
		return qtTrId("dess_error_soc_low");
	case DynamicEss_ErrorCode_BatteryCapacityUnset:
		//% "Battery capacity not set"
		return qtTrId("dess_error_battery_capacity_unset");
	case DynamicEss_ErrorCode_DessDisabled:
		//% "Dynamic ESS disabled"
		return qtTrId("dess_error_dess_disabled");
	case DynamicEss_ErrorCode_ChargeControlNotAcquired:
		//% "Charge control not available"
		return qtTrId("dess_error_charge_control_not_acquired");
	default:
		return statusText_unknown();
	}
}

QString Enums::dynamicEss_errorHint(DynamicEss_ErrorCode error, DynamicEss_Mode mode) const
{
	switch (error) {
	case DynamicEss_ErrorCode_NoEss:
		//% "Dynamic ESS needs an ESS-capable inverter/charger."
		return qtTrId("dess_error_hint_no_ess");
	case DynamicEss_ErrorCode_EssMode:
		//% "Set the ESS mode to Optimised. Keep batteries charged and External control are not supported."
		return qtTrId("dess_error_hint_ess_mode");
	case DynamicEss_ErrorCode_NoMatchingSchedule:
		if (mode == DynamicEss_Mode_NodeRed) {
			//% "Node-RED has not written a schedule for now. Check the flow that sets the Dynamic ESS schedule."
			return qtTrId("dess_error_hint_no_matching_schedule_node_red");
		}
		//% "VRM has not sent a schedule for now. Check the internet connection of the GX device."
		return qtTrId("dess_error_hint_no_matching_schedule");
	case DynamicEss_ErrorCode_SocLow:
		//% "The battery SOC or the minimum SOC of the system is not known, for example during a firmware update or when the battery monitor is not reporting."
		return qtTrId("dess_error_hint_soc_low");
	case DynamicEss_ErrorCode_BatteryCapacityUnset:
		//% "Set the battery capacity in the Dynamic ESS settings on the VRM Portal."
		return qtTrId("dess_error_hint_battery_capacity_unset");
	case DynamicEss_ErrorCode_ChargeControlNotAcquired:
		//% "Another function controls battery charging: ESS scheduled charge levels or load shedding."
		return qtTrId("dess_error_hint_charge_control_not_acquired");
	default:
		return QString();
	}
}

Enums* Enums::create(QQmlEngine *engine, QJSEngine *jsEngine)
{
	Q_UNUSED(engine)
	Q_UNUSED(jsEngine)

	static Enums *instance = new Enums;
	return instance;
}

}
}

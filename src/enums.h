/*
** Copyright (C) 2023 Victron Energy B.V.
** See LICENSE.txt for license information.
*/

#ifndef VICTRON_VENUSOS_GUI_V2_ENUMS_H
#define VICTRON_VENUSOS_GUI_V2_ENUMS_H

#include <QQmlEngine>
#include <QObject>

namespace Victron {
namespace VenusOS {

/*
** Define all enums here in C++ rather than in QML files.
*/

class Enums : public QObject
{
	Q_OBJECT
	QML_NAMED_ELEMENT(VenusOS)
	QML_SINGLETON

public:
	explicit Enums(QObject *parent = nullptr);
	~Enums() override;

	enum AsymmetricRoundedRectangle_RoundedSide {
		AsymmetricRoundedRectangle_RoundedSide_All,    // allow all sides to be rounded, show all borders
		AsymmetricRoundedRectangle_RoundedSide_Left,   // round left, hide right border
		AsymmetricRoundedRectangle_RoundedSide_Right,  // round right, hide left border
		AsymmetricRoundedRectangle_RoundedSide_Top,    // round top, hide bottom border
		AsymmetricRoundedRectangle_RoundedSide_Bottom, // round bottom, hide top border
		AsymmetricRoundedRectangle_RoundedSide_NoneHorizontal // no rounding, show top/bottom borders only
	};
	Q_ENUM(AsymmetricRoundedRectangle_RoundedSide)

	enum Gauges_ValueType {
		Gauges_ValueType_NeutralPercentage,
		Gauges_ValueType_RisingPercentage,
		Gauges_ValueType_FallingPercentage
	};
	Q_ENUM(Gauges_ValueType)

	enum StatusBar_LeftButton {
		StatusBar_LeftButton_None,
		StatusBar_LeftButton_ControlsInactive,
		StatusBar_LeftButton_ControlsActive,
		StatusBar_LeftButton_Back
	};
	Q_ENUM(StatusBar_LeftButton)

	enum StatusBar_RightButton {
		StatusBar_RightButton_None,
		StatusBar_RightButton_SidePanelInactive,
		StatusBar_RightButton_SidePanelActive,
		StatusBar_RightButton_Add,
		StatusBar_RightButton_Refresh
	};
	Q_ENUM(StatusBar_RightButton)

	enum Units_Type {
		Units_None = 0,
		Units_Amp,
		Units_AmpHour,
		Units_AmpHourPerKilometre,
		Units_AmpHourPerMile,
		Units_AmpHourPerNauticalMile,
		Units_CardinalDirection,
		Units_Energy_KiloWattHour,
		Units_Foot,
		Units_Hectopascal,
		Units_Hertz,
		Units_Kilometre,
		Units_Kilopascal,
		Units_Lux,
		Units_Metre,
		Units_MicrogramPerCubicMeter,
		Units_Mile,
		Units_Nautical_Mile,
		Units_NewtonMeter,
		Units_PartsPerMillion,
		Units_Percentage,
		Units_PowerFactor,
		Units_RevolutionsPerMinute,
		Units_Speed_KilometresPerHour,
		Units_Speed_Knots,
		Units_Speed_MetresPerSecond,
		Units_Speed_MilesPerHour,
		Units_Temperature_Celsius,
		Units_Temperature_Fahrenheit,
		Units_Temperature_Kelvin,
		Units_Time_Day,
		Units_Time_Hour,
		Units_Time_Minute,
		Units_Time_Second,
		Units_VoltAmpere,
		Units_VoltAmpereReactive,
		Units_Volt_AC,
		Units_Volt_DC,
		Units_Volume_CubicMetre,
		Units_Volume_GallonImperial,
		Units_Volume_GallonUS,
		Units_Volume_Litre,
		Units_Watt,
		Units_WattsPerSquareMetre,
		Units_WattHourPerKilometre,
		Units_WattHourPerMile,
		Units_WattHourPerNauticalMile,

		Units_Type_Max = Units_WattHourPerNauticalMile
	};
	Q_ENUM(Units_Type)

	enum Units_Scale {
		Units_Scale_None = 0,
		Units_Scale_Kilo,
		Units_Scale_Mega,
		Units_Scale_Giga,
		Units_Scale_Tera,
	};
	Q_ENUM(Units_Scale)

	enum Units_Precision {
		Units_Precision_Default       = -1, // per-unit default precision
		Units_Precision_ZeroDecimals  = 0,
		Units_Precision_OneDecimal    = 1,
		Units_Precision_TwoDecimals   = 2,
		Units_Precision_ThreeDecimals = 3
	};
	Q_ENUM(Units_Precision)

	enum User_AccessType {
		User_AccessType_User,
		User_AccessType_Installer,
		User_AccessType_SuperUser,
		User_AccessType_Service
	};
	Q_ENUM(User_AccessType)

	enum OverviewWidget_Type {
		OverviewWidget_Type_Unknown,
		OverviewWidget_Type_AcInputPriority,
		OverviewWidget_Type_AcInputOther,

		// DC inputs
		OverviewWidget_Type_Alternator,
		OverviewWidget_Type_DcGenerator,
		OverviewWidget_Type_FuelCell,
		OverviewWidget_Type_GenericDcSource,
		OverviewWidget_Type_AcCharger,
		OverviewWidget_Type_DcCharger,
		OverviewWidget_Type_WaterGenerator,
		OverviewWidget_Type_ShaftGenerator,
		OverviewWidget_Type_WindCharger,

		OverviewWidget_Type_Solar,
		OverviewWidget_Type_VeBusDevice,
		OverviewWidget_Type_Battery,
		OverviewWidget_Type_AcLoads,
		OverviewWidget_Type_DcLoads,
		OverviewWidget_Type_EssentialLoads,
		OverviewWidget_Type_Evcs
	};
	Q_ENUM(OverviewWidget_Type)

	enum OverviewWidget_Size {
		OverviewWidget_Size_Zero = 0,
		OverviewWidget_Size_XS,
		OverviewWidget_Size_S,
		OverviewWidget_Size_M,
		OverviewWidget_Size_L,
		OverviewWidget_Size_XL
	};
	Q_ENUM(OverviewWidget_Size)

	enum OverviewWidget_PreferredSize {
		OverviewWidget_PreferredSize_Any,
		OverviewWidget_PreferredSize_PreferLarge,
		OverviewWidget_PreferredSize_LargeOnly
	};
	Q_ENUM(OverviewWidget_PreferredSize)

	enum WidgetConnector_Location {
		WidgetConnector_Location_Left,
		WidgetConnector_Location_Right,
		WidgetConnector_Location_Top,
		WidgetConnector_Location_Bottom
	};
	Q_ENUM(WidgetConnector_Location)

	enum WidgetConnector_Straighten {
		WidgetConnector_Straighten_None,
		WidgetConnector_Straighten_StartToEnd,
		WidgetConnector_Straighten_EndToStart
	};
	Q_ENUM(WidgetConnector_Straighten)

	enum WidgetConnector_AnimationMode {
		WidgetConnector_AnimationMode_NotAnimated,
		WidgetConnector_AnimationMode_StartToEnd,
		WidgetConnector_AnimationMode_EndToStart
	};
	Q_ENUM(WidgetConnector_AnimationMode)

	enum AcInputs_InputSource {
		AcInputs_InputSource_NotAvailable = 0,
		AcInputs_InputSource_Grid,
		AcInputs_InputSource_Generator,
		AcInputs_InputSource_Shore,
		AcInputs_InputSource_Inverting = 240
	};
	Q_ENUM(AcInputs_InputSource)

	enum DcMeter_Type {
		DcMeter_Type_AcCharger,
		DcMeter_Type_Alternator,
		DcMeter_Type_BilgePump,
		DcMeter_Type_DcCharger,
		DcMeter_Type_DcSystem,
		DcMeter_Type_ElectricDrive,
		DcMeter_Type_Fridge,
		DcMeter_Type_FuelCell,
		DcMeter_Type_GenericLoad,
		DcMeter_Type_GenericMeter,
		DcMeter_Type_GenericSource,
		DcMeter_Type_Genset,
		DcMeter_Type_Inverter,
		DcMeter_Type_ShaftGenerator,
		DcMeter_Type_SolarCharger,
		DcMeter_Type_WaterGenerator,
		DcMeter_Type_WaterHeater,
		DcMeter_Type_WaterPump,
		DcMeter_Type_WindCharger
	};
	Q_ENUM(DcMeter_Type)

	enum MonitorMode_Type {
		MonitorMode_DcSource_Generic = -1,
		MonitorMode_DcSource_AcCharger = -2,
		MonitorMode_DcSource_DcCharger = -3,
		MonitorMode_DcSource_WaterGenerator = -4,
		MonitorMode_DcSource_ShaftGenerator = -7,
		MonitorMode_DcSource_WindCharger = -8,
		MonitorMode_DcLoad_Generic = 1,
		MonitorMode_DcLoad_Fridge = 3,
		MonitorMode_DcLoad_WaterPump = 4,
		MonitorMode_DcLoad_BilgePump = 5,
		MonitorMode_DcLoad_Inverter = 7,
		MonitorMode_DcLoad_WaterHeater = 8,
		MonitorMode_Unknown = 1000
	};
	Q_ENUM(MonitorMode_Type)

	enum EnvironmentInput_Status {
		EnvironmentInput_Status_Ok = 0,
		EnvironmentInput_Status_Disconnected,
		EnvironmentInput_Status_ShortCircuited,
		EnvironmentInput_Status_ReversePolarity,
		EnvironmentInput_Status_Unknown
	};
	Q_ENUM(EnvironmentInput_Status)

	enum Battery_Mode {
		Battery_Mode_Idle,
		Battery_Mode_Charging,
		Battery_Mode_Discharging
	};
	Q_ENUM(Battery_Mode)

	enum Battery_State {
		Battery_State_Running = 9,
		Battery_State_Error = 10,
		Battery_State_Unknown = 11,
		Battery_State_Shutdown = 12,
		Battery_State_Updating = 13,
		Battery_State_Standby = 14,
		Battery_State_GoingToRun = 15,
		Battery_State_Precharging = 16,
		Battery_State_ContactorCheck = 17,
		Battery_State_Pending = 18
	};
	Q_ENUM(Battery_State)

	enum Battery_Balancer_Status {
		Battery_Balancer_Unknown = 0,
		Battery_Balancer_Balanced,
		Battery_Balancer_Balancing,
		Battery_Balancer_Imbalance
	};
	Q_ENUM(Battery_Balancer_Status)

	enum Battery_Status {
		Battery_Status_Balanced = (1ul << 0),
		Battery_Status_Imbalance = (1ul << 1),
		Battery_Status_Balancing = (1ul << 2),
		Battery_Status_Overvoltage = (1ul << 3),
		Battery_Status_Undervoltage = (1ul << 4),
		Battery_Status_Low_Temperature_ATC = (1ul << 5),
		Battery_Status_High_Temperature_ATC = (1ul << 6),
		Battery_Status_Cell_Error = (1ul << 7),
		Battery_Status_High_Temperature_ATD = (1ul << 8),
		Battery_Status_High_Cell_Voltage = (1ul << 9),
		Battery_Status_Update_Failure = (1ul << 10),
		Battery_Status_Charge_Overcurrent_Warning = (1ul << 11),
		Battery_Status_Charge_Overcurrent_Alarm = (1ul << 12),
		Battery_Status_Discharge_Overcurrent_Warning = (1ul << 13),
		Battery_Status_Discharge_Overcurrent_Alarm = (1ul << 14),
		Battery_Status_Low_Cell_Voltage = (1ul << 15),
		Battery_Status_Low_Temperature_ATD = (1ul << 16)
	};
	Q_ENUM(Battery_Status)

	enum Ess_State {
		Ess_State_OptimizedWithBatteryLife,
		Ess_State_OptimizedWithoutBatteryLife,
		Ess_State_KeepBatteriesCharged,
		Ess_State_ExternalControl
	};
	Q_ENUM(Ess_State)

	enum Ess_Hub4ModeState {
		Ess_Hub4ModeState_PhaseCompensation = 1,
		Ess_Hub4ModeState_PhaseSplit = 2,
		Ess_Hub4ModeState_Disabled = 3
	};
	Q_ENUM(Ess_Hub4ModeState)

	enum Ess_BatteryLifeState {
		Ess_BatteryLifeState_Disabled = 0,
		Ess_BatteryLifeState_Restart,
		Ess_BatteryLifeState_Default,
		Ess_BatteryLifeState_Absorption,
		Ess_BatteryLifeState_Float,
		Ess_BatteryLifeState_Discharged,
		Ess_BatteryLifeState_ForceCharge,
		Ess_BatteryLifeState_Sustain,
		Ess_BatteryLifeState_LowSocCharge,
		Ess_BatteryLifeState_KeepCharged,
		Ess_BatteryLifeState_SocGuardDefault,
		Ess_BatteryLifeState_SocGuardDischarged,
		Ess_BatteryLifeState_SocGuardLowSocCharge
	};
	Q_ENUM(Ess_BatteryLifeState)

	enum Generators_State {
		Generators_State_Stopped = 0,
		Generators_State_Running = 1,
		Generators_State_WarmUp = 2,
		Generators_State_CoolDown = 3,
		Generators_State_Stopping = 4,
		Generators_State_StoppedByTankLevel = 5,
		Generators_State_Error = 10
	};
	Q_ENUM(Generators_State)

	enum Generators_RunningBy {
		Generators_RunningBy_NotRunning = 0,
		Generators_RunningBy_Manual,
		Generators_RunningBy_PeriodicRun,
		Generators_RunningBy_LossOfCommunication,
		Generators_RunningBy_Soc,
		Generators_RunningBy_AcLoad,
		Generators_RunningBy_BatteryCurrent,
		Generators_RunningBy_BatteryVoltage,
		Generators_RunningBy_InverterHighTemperature,
		Generators_RunningBy_InverterOverload
	};
	Q_ENUM(Generators_RunningBy)

	enum Inverter_Mode {
		Inverter_Mode_On = 2,
		Inverter_Mode_Off = 4,
		Inverter_Mode_Eco = 5
	};
	Q_ENUM(Inverter_Mode)

	enum InverterCharger_Mode {
		InverterCharger_Mode_ChargerOnly = 1,
		InverterCharger_Mode_InverterOnly,
		InverterCharger_Mode_On,
		InverterCharger_Mode_Off,
		InverterCharger_Mode_Passthrough = 251,
	};
	Q_ENUM(InverterCharger_Mode)

	enum VeBusDevice_ChargeState {
		VeBusDevice_ChargeState_InitializingCharger,
		VeBusDevice_ChargeState_Bulk,
		VeBusDevice_ChargeState_Absorption,
		VeBusDevice_ChargeState_Float,
		VeBusDevice_ChargeState_Storage,
		VeBusDevice_ChargeState_AbsorbRepeat,
		VeBusDevice_ChargeState_ForcedAbsorb,
		VeBusDevice_ChargeState_Equalize,
		VeBusDevice_ChargeState_BulkStopped,
		VeBusDevice_ChargeState_Unknown
	};
	Q_ENUM(VeBusDevice_ChargeState)

	enum VeBusDevice_Backup_Restore_Action {
		VeBusDevice_Backup_Restore_Action_None = 0,
		VeBusDevice_Backup_Restore_Action_Backup,
		VeBusDevice_Backup_Restore_Action_Restore,
		VeBusDevice_Backup_Restore_Action_Delete
	};
	Q_ENUM(VeBusDevice_Backup_Restore_Action)

	enum VeBusDevice_Bms_Type { // TODO: this is not documented, it is hard coded in gui-v1. Update when doco becomes available
		VeBusDevice_Bms_Type_VeBus = 2
	};
	Q_ENUM(VeBusDevice_Bms_Type)

	enum Relays_State {
		Relays_State_Inactive = 0,
		Relays_State_Active
	};
	Q_ENUM(Relays_State)

	// Values are from gui-v1 SystemState.qml
	enum System_State {
		System_State_Off = 0x00,
		System_State_LowPower = 0x01,
		System_State_FaultCondition = 0x02,
		System_State_BulkCharging = 0x03,
		System_State_AbsorptionCharging = 0x04,
		System_State_FloatCharging = 0x05,
		System_State_StorageMode = 0x06,
		System_State_EqualizationCharging = 0x07,
		System_State_PassThrough = 0x08,
		System_State_Inverting = 0x09,
		System_State_Assisting = 0x0A,
		System_State_PowerSupplyMode = 0x0B,
		System_State_Sustain = 0xF4,

		System_State_Wakeup = 0xF5,
		System_State_RepeatedAbsorption = 0xF6,
		System_State_AutoEqualize = 0xF7,
		System_State_BatterySafe = 0xF8,
		System_State_LoadDetect = 0xF9,
		System_State_Blocked = 0xFA,
		System_State_Test = 0xFB,
		System_State_ExternalControl = 0xFC,

		// These are not VEBUS states, they are system states used with ESS
		System_State_Discharging = 0x100,
		System_State_SystemSustain = 0x101,
		System_State_Recharge = 0x102,
		System_State_ScheduledCharge = 0x103,
		System_State_DynamicESS = 0x104
	};
	Q_ENUM(System_State)

	enum System_HubSetting {
		System_HubSetting_Hub_1 = 1,
		System_HubSetting_Hub_2,
		System_HubSetting_Hub_3,
		System_HubSetting_Ess
	};
	Q_ENUM(System_HubSetting)

	enum BriefView_Unit {
		BriefView_Unit_None,
		BriefView_Unit_Absolute,
		BriefView_Unit_Percentage
	};
	Q_ENUM(BriefView_Unit)

	enum BriefView_CentralGauge_Type {
		BriefView_CentralGauge_None,
		BriefView_CentralGauge_BatteryId,
		BriefView_CentralGauge_SystemBattery,
		BriefView_CentralGauge_TankAggregate,
		BriefView_CentralGauge_TankId
	};
	Q_ENUM(BriefView_CentralGauge_Type)

	enum Tank_Type {
		// These values align with tank types from dbus
		// see: https://github.com/victronenergy/venus/wiki/dbus#tank-levels
		Tank_Type_Fuel = 0,
		Tank_Type_FreshWater,
		Tank_Type_WasteWater,
		Tank_Type_LiveWell,
		Tank_Type_Oil,
		Tank_Type_BlackWater,
		Tank_Type_Gasoline,
		Tank_Type_Diesel,
		Tank_Type_LPG,
		Tank_Type_LNG,
		Tank_Type_HydraulicOil,
		Tank_Type_RawWater,

		// Added for convenience as these options are combined with the tanks on Brief page gauges
		Tank_Type_None = 999,
		Tank_Type_Battery = 1000
	};
	Q_ENUM(Tank_Type)

	enum Tank_Status {
		Tank_Status_Ok = 0,
		Tank_Status_Open_Circuit,
		Tank_Status_ShortCircuited,
		Tank_Status_ReversePolarity,
		Tank_Status_Unknown,
		Tank_Status_Error
	};
	Q_ENUM(Tank_Status)

	enum ModalDialog_DoneOptions {
		ModalDialog_DoneOptions_NoOptions,
		ModalDialog_DoneOptions_CancelOnly,
		ModalDialog_DoneOptions_OkOnly,
		ModalDialog_DoneOptions_OkAndCancel,
		ModalDialog_DoneOptions_SetAndCancel
	};
	Q_ENUM(ModalDialog_DoneOptions)

	enum PageManager_InteractionMode {
		PageManager_InteractionMode_Interactive,
		PageManager_InteractionMode_EnterIdleMode,   // Fade out nav bar
		PageManager_InteractionMode_BeginFullScreen, // Slide out nav bar, expand UI layout
		PageManager_InteractionMode_Idle,
		PageManager_InteractionMode_EndFullScreen,   // Slide in nav bar, compress UI layout
		PageManager_InteractionMode_ExitIdleMode     // Fade in nav bar
	};
	Q_ENUM(PageManager_InteractionMode)

	// Splash sequence. Only SplashSequence advances this.
	enum Splash_Phase {
		Splash_Phase_Waiting,            // logo and progress visible
		Splash_Phase_HidingProgress,     // hide progress and status, then pause
		Splash_Phase_FadingLogo,         // fade logo text and icon
		Splash_Phase_PlayingGauge,       // gauge intro animation
		Splash_Phase_WaitingForPreload,  // intro paused, page compile not finished
		Splash_Phase_FadingOut,          // splash opacity fade
		Splash_Phase_Hidden              // splash dismissed
	};
	Q_ENUM(Splash_Phase)

	// Informative, derived view of application startup. Global.startupPhase is a
	// read-only function of existing signals: it describes the boot, it does not
	// drive it. Splash_Phase is the sub-state while in Startup_Phase_Splash.
	enum Startup_Phase {
		Startup_Phase_LoadingBackend,  // waiting for BackendConnection to become Ready
		Startup_Phase_LoadingData,     // backend ready, app building data sources
		Startup_Phase_LoadingUi,       // app data ready, ApplicationContent/SwipeView pages building
		Startup_Phase_Splash,          // pages built, splash animation and page preload running
		Startup_Phase_Running          // splash hidden, UI interactive
	};
	Q_ENUM(Startup_Phase)

	enum Switch_ForcedMode {
		Switch_ForcedOff = 2,
		Switch_ForcedOn = 3
	};
	Q_ENUM(Switch_ForcedMode)

	enum Switch_DeviceState {
		Switch_DeviceState_Connected = 0x100,
		Switch_DeviceState_Over_Temperature,
		Switch_DeviceState_Temperature_Warning,
		Switch_DeviceState_Channel_Fault,
		Switch_DeviceState_Channel_Tripped,
		Switch_DeviceState_Under_Voltage
	};
	Q_ENUM(Switch_DeviceState)

	enum GenericInput_Type {
		GenericInput_Type_Discrete = 0,
		GenericInput_Type_UnrangedValue = 1,
		GenericInput_Type_RangedValue = 2,
		GenericInput_Type_Temperature = 3,

		// Update this value whenever new types are added.
		GenericInput_Type_MaxSupportedType = GenericInput_Type_Temperature
	};
	Q_ENUM(GenericInput_Type)

	enum GenericInput_Status {
		GenericInput_Status_On = 0x00,
		GenericInput_Status_Fault = 0x01,
		GenericInput_Status_SensorBatteryLow = 0x02,
	};
	Q_ENUM(GenericInput_Status)

	enum SwitchableOutput_Type {
		SwitchableOutput_Type_Momentary,
		SwitchableOutput_Type_Toggle,
		SwitchableOutput_Type_Dimmable,
		SwitchableOutput_Type_TemperatureSetpoint,
		SwitchableOutput_Type_SteppedSwitch,
		SwitchableOutput_Type_Slave = 5,
		SwitchableOutput_Type_Dropdown,
		SwitchableOutput_Type_BasicSlider,
		SwitchableOutput_Type_NumericInput,
		SwitchableOutput_Type_ThreeStateSwitch,
		SwitchableOutput_Type_BilgePump,
		SwitchableOutput_Type_ColorDimmerRgb,
		SwitchableOutput_Type_ColorDimmerCct,
		SwitchableOutput_Type_ColorDimmerRgbW,

		// Update this value whenever new types are added.
		SwitchableOutput_Type_MaxSupportedType = SwitchableOutput_Type_ColorDimmerRgbW
	};
	Q_ENUM(SwitchableOutput_Type)

	enum SwitchableOutput_Function {
		SwitchableOutput_Function_Disabled = -1,
		SwitchableOutput_Function_Alarm = 0,
		SwitchableOutput_Function_GeneratorStartStop,
		SwitchableOutput_Function_Manual,
		SwitchableOutput_Function_Tank_Pump,
		SwitchableOutput_Function_Temperature,
		SwitchableOutput_Function_GensetHelperRelay,
		SwitchableOutput_Function_OpportunityLoad,

		SwitchableOutput_Function_MaxSupportedType = SwitchableOutput_Function_OpportunityLoad
	};
	Q_ENUM(SwitchableOutput_Function)


	enum SwitchableOutput_Status {
		SwitchableOutput_Status_Off                 = 0x00,
		SwitchableOutput_Status_Powered             = 0x01,
		SwitchableOutput_Status_Tripped             = 0x02,
		SwitchableOutput_Status_OverTemperature     = 0x04,
		SwitchableOutput_Status_OverTemperature_Tripped = 0x06,
		SwitchableOutput_Status_OutputFault         = 0x08,
		SwitchableOutput_Status_On                  = 0x09, // inputActive + active
		SwitchableOutput_Status_ShortFault          = 0x10,
		SwitchableOutput_Status_Disabled            = 0x20,
		SwitchableOutput_Status_Disabled_Tripped    = 0x22, // TripLowVoltage
		SwitchableOutput_Status_Disabled_OverTemperature = 0x24,
		SwitchableOutput_Status_Disabled_On         = 0x29, // user control disallowed, but on
		SwitchableOutput_Status_Bypassed            = 0x40,
		SwitchableOutput_Status_Bypassed_Tripped    = 0x42,
		SwitchableOutput_Status_Bypassed_OverTemperature = 0x44,
		SwitchableOutput_Status_ExternalControl     = 0x80,
		SwitchableOutput_Status_ExternalControl_Tripped = 0x82,
		SwitchableOutput_Status_ExternalControl_OverTemperature = 0x84
	};
	Q_ENUM(SwitchableOutput_Status)

	enum SwitchableOutput_SwitchMode {
		SwitchableOutput_SwitchMode_Disabled,
		SwitchableOutput_SwitchMode_PermanentOn,
		SwitchableOutput_SwitchMode_Switching,
	};
	Q_ENUM(SwitchableOutput_SwitchMode)

	enum IOChannel_ShowUI {
		IOChannel_ShowUI_Off = 0x0,
		IOChannel_ShowUI_Always = 0x1,
		IOChannel_ShowUI_Local = 0x2,
		IOChannel_ShowUI_Remote = 0x4,
		IOChannel_ShowUI_Watch = 0x8,
		IOChannel_ShowUI_AllPlatforms = IOChannel_ShowUI_Local | IOChannel_ShowUI_Remote | IOChannel_ShowUI_Watch,
	};
	Q_ENUM(IOChannel_ShowUI)
	Q_DECLARE_FLAGS(IOChannel_ShowUIFlag, IOChannel_ShowUI)

	enum IOChannel_Capability {
		IOChannel_Capability_None = 0x0,
		IOChannel_Capability_Watch = 0x1,
	};
	Q_ENUM(IOChannel_Capability)

	enum Notification_Type {
		Notification_Warning,
		Notification_Alarm,
		Notification_Info
	};
	Q_ENUM(Notification_Type)

	enum Storage_MountState {
		Storage_NotMounted,
		Storage_Mounted,
		Storage_UnmountRequested,
		Storage_UnmountBusy
	};
	Q_ENUM(Storage_MountState)

	enum CanBusProfile_Type {
		CanBusProfile_Disabled,
		CanBusProfile_Vecan,
		CanBusProfile_VecanAndCanBms,
		CanBusProfile_CanBms500,
		CanBusProfile_Oceanvolt,
		CanBusProfile_None250,
		CanBusProfile_RvC,
		CanBusProfile_HighVoltage,
		CanBusProfile_None500,
		CanBusProfile_CanOpenMotordrive250,
		CanBusProfile_CanOpenMotordrive500
	};
	Q_ENUM(CanBusProfile_Type)

	enum CanBusConfig_Type {
		// "any" means, any of the for Venus tested protocols, before supporting the
		// hv-can-bus (CAN-fd). That is classic CAN up to 500 kbit/s.
		CanBusConfig_AnyBus,
		CanBusConfig_ForcedCanBusBms,
		CanBusConfig_ForcedVeCan,
		// High Voltage CAN can send CAN fd frames as well. Hence CAN interfaces must
		// explicitly indicate it is supported, not only that CAN-fd messages are
		// supported, but also to assure the device can keep up with the higher
		// througput. The HV protocol uses upto 1Mbit/s at the moment.
		CanBusConfig_AnyBusAndHv
	};
	Q_ENUM(CanBusConfig_Type)

	enum Temperature_DeviceType {
		Temperature_DeviceType_Battery = 0,
		Temperature_DeviceType_Fridge,
		Temperature_DeviceType_Generic,
		Temperature_DeviceType_Room,
		Temperature_DeviceType_Outdoor,
		Temperature_DeviceType_WaterHeater,
		Temperature_DeviceType_Freezer
	};
	Q_ENUM(Temperature_DeviceType)

	enum Firmware_AutoUpdate {
		Firmware_AutoUpdate_Disabled,
		Firmware_AutoUpdate_CheckAndUpdate,
		Firmware_AutoUpdate_CheckOnly
	};
	Q_ENUM(Firmware_AutoUpdate)

	enum Firmware_UpdateType {
		Firmware_UpdateType_Online,
		Firmware_UpdateType_Offline
	};
	Q_ENUM(Firmware_UpdateType)

	enum Security_Profile {
		Security_Profile_Secured,
		Security_Profile_Weak,
		Security_Profile_Unsecured,
		Security_Profile_Indeterminate
	};
	Q_ENUM(Security_Profile)

	enum Vrm_PortalMode {
		Vrm_PortalMode_Off,
		Vrm_PortalMode_ReadOnly,
		Vrm_PortalMode_Full
	};
	Q_ENUM(Vrm_PortalMode)

	enum RemoteConsoleColorMode {
		RemoteConsoleColorMode_FollowDisplayMode,
		RemoteConsoleColorMode_FollowSystemTheme
	};
	Q_ENUM(RemoteConsoleColorMode)

	enum DigitalInput_Type {
		DigitalInput_Type_Disabled,
		DigitalInput_Type_PulseMeter,
		DigitalInput_Type_DoorAlarm,
		DigitalInput_Type_BilgePump,
		DigitalInput_Type_BilgeAlarm,
		DigitalInput_Type_BurglarAlarm,
		DigitalInput_Type_SmokeAlarm,
		DigitalInput_Type_FireAlarm,
		DigitalInput_Type_CO2Alarm,
		DigitalInput_Type_Generator,
		// 10 is not used
		DigitalInput_Type_TouchInputControl = 11,
		DigitalInput_Type_SurgeProtectionAlarm
	};
	Q_ENUM(DigitalInput_Type)

	enum DigitalInput_State {
		DigitalInput_State_Low,
		DigitalInput_State_High,
		DigitalInput_State_Off,
		DigitalInput_State_On,
		DigitalInput_State_No,
		DigitalInput_State_Yes,
		DigitalInput_State_Open,
		DigitalInput_State_Closed,
		DigitalInput_State_OK,
		DigitalInput_State_Alarm,
		DigitalInput_State_Running,
		DigitalInput_State_Stopped
	};
	Q_ENUM(DigitalInput_State)

	// Latitude/Longitude string format, as saved to localsettings /Settings/Gps/Format.
	enum GpsData_Format {
		GpsData_Format_DegreesMinutesSeconds,
		GpsData_Format_DecimalDegrees,
		GpsData_Format_DegreesMinutes
	};
	Q_ENUM(GpsData_Format)

	enum CardinalDirection {
		CardinalDirection_North,
		CardinalDirection_South,
		CardinalDirection_East,
		CardinalDirection_West,
	};
	Q_ENUM(CardinalDirection)

	// These values are defined on the cerbo in /usr/sbin/resolv-watch script
	// that monitors which connection is the one active from all the avaiable ones.
	enum NetworkConnection_Type {
		NetworkConnection_None,
		NetworkConnection_Ethernet,
		NetworkConnection_WiFi,
		NetworkConnection_GSM
	};
	Q_ENUM(NetworkConnection_Type)

	enum NodeRed_Mode {
		NodeRed_Mode_Disabled,
		NodeRed_Mode_Enabled,
		NodeRed_Mode_EnabledWithSafeMode
	};
	Q_ENUM(NodeRed_Mode)

	enum SolarCharger_State {
		SolarCharger_State_Off,
		SolarCharger_State_Fault = 2,
		SolarCharger_State_Bulk,
		SolarCharger_State_Absorption,
		SolarCharger_State_Float,
		SolarCharger_State_Storage,
		SolarCharger_State_Equalize,
		SolarCharger_State_ExternalControl = 252,
	};
	Q_ENUM(SolarCharger_State)

	enum Link_NetworkStatus {
		Link_NetworkStatus_Slave,
		Link_NetworkStatus_GroupMaster,
		Link_NetworkStatus_InstanceMaster,
		Link_NetworkStatus_GroupAndInstanceMaster,
		Link_NetworkStatus_Standalone,
		Link_NetworkStatus_StandaloneAndGroupMaster
	};
	Q_ENUM(Link_NetworkStatus)

	enum Evcs_Status {
		Evcs_Status_Disconnected,
		Evcs_Status_Connected,
		Evcs_Status_Charging,
		Evcs_Status_Charged,
		Evcs_Status_WaitingForSun,
		Evcs_Status_WaitingForRFID,
		Evcs_Status_WaitingForStart,
		Evcs_Status_LowStateOfCharge,
		Evcs_Status_GroundTestError,
		Evcs_Status_WeldedContactsError,
		Evcs_Status_CpInputTestError,
		Evcs_Status_ResidualCurrentDetected,
		Evcs_Status_UndervoltageDetected,
		Evcs_Status_OvervoltageDetected,
		Evcs_Status_OverheatingDetected,
		Evcs_Status_ChargingLimit = 20,
		Evcs_Status_StartCharging,
		Evcs_Status_SwitchingToThreePhase,
		Evcs_Status_SwitchingToSinglePhase,
		Evcs_Status_StopCharging,
		Evcs_Status_Standby = 25
	};
	Q_ENUM(Evcs_Status)

	enum Evcs_Mode {
		Evcs_Mode_Manual,
		Evcs_Mode_Auto,
		Evcs_Mode_Scheduled
	};
	Q_ENUM(Evcs_Mode)

	enum Evcs_GxAutoModeSource {
		Evcs_GxAutoModeSource_OpportunityLoads = 1,
		Evcs_GxAutoModeSource_DynamicEss,
		Evcs_GxAutoModeSource_Ocpp,
		Evcs_GxAutoModeSource_OtherS2 = 100,
		Evcs_GxAutoModeSource_OtherDbus
	};
	Q_ENUM(Evcs_GxAutoModeSource)

	enum AcPosition {
		AcPosition_AcOutput,
		AcPosition_AcInput,
		AcPosition_Unknown = 100
	};
	Q_ENUM(AcPosition)

	enum PvInverter_StatusCode {
		PvInverter_StatusCode_Startup0,
		PvInverter_StatusCode_Startup1,
		PvInverter_StatusCode_Startup2,
		PvInverter_StatusCode_Startup3,
		PvInverter_StatusCode_Startup4,
		PvInverter_StatusCode_Startup5,
		PvInverter_StatusCode_Startup6,
		PvInverter_StatusCode_Running,
		PvInverter_StatusCode_Standby,
		PvInverter_StatusCode_BootLoading,
		PvInverter_StatusCode_Error,
		PvInverter_StatusCode_RunningMPPT,
		PvInverter_StatusCode_RunningThrottled
	};
	Q_ENUM(PvInverter_StatusCode)

	enum PvInverter_Position {
		PvInverter_Position_ACInput,
		PvInverter_Position_ACOutput,
		PvInverter_Position_ACInput2,
	};
	Q_ENUM(PvInverter_Position)

	enum Genset_StatusCode {
		Genset_StatusCode_Standby,
		Genset_StatusCode_Startup1,
		Genset_StatusCode_Startup2,
		Genset_StatusCode_Startup3,
		Genset_StatusCode_Startup4,
		Genset_StatusCode_Startup5,
		Genset_StatusCode_Startup6,
		Genset_StatusCode_Startup7,
		Genset_StatusCode_Running,
		Genset_StatusCode_Stopping,
		Genset_StatusCode_Error,
	};
	Q_ENUM(Genset_StatusCode)

	enum Genset_ErrorCode {
		Genset_ErrorCode_NoError,
		Genset_ErrorCode_RemoteSwitchControlDisabled,
		Genset_ErrorCode_GeneratorInFaultCondition,
		Genset_ErrorCode_GeneratorNotDetectedAtAcInput,
		Genset_ErrorCode_EmptyCustomEnabledGensetsGroup
	};
	Q_ENUM(Genset_ErrorCode)

	enum Alarm_Level {
		Alarm_Level_OK,
		Alarm_Level_Warning,
		Alarm_Level_Alarm
	};
	Q_ENUM(Alarm_Level)

	enum TrackerName_Format {
		TrackerName_WithDevicePrefix,
		TrackerName_NoDevicePrefix
	};
	Q_ENUM(TrackerName_Format)

	enum InputValidation_Result {
		InputValidation_Result_Unknown,
		InputValidation_Result_OK,
		InputValidation_Result_Warning,
		InputValidation_Result_Error,
	};
	Q_ENUM(InputValidation_Result)

	enum InputValidation_ValidateMode {
		InputValidation_ValidateOnly,
		InputValidation_ValidateAndSave,
	};
	Q_ENUM(InputValidation_ValidateMode)

	enum OnboardingState {
		OnboardingState_NotDone,
		OnboardingState_DoneNative = 0x01,
		OnboardingState_DoneWasm = 0x02
	};
	Q_ENUM(OnboardingState)
	Q_DECLARE_FLAGS(OnboardingStateFlag, OnboardingState)

	enum StartPage_Mode {
		StartPage_Mode_AutoSelect,
		StartPage_Mode_UserSelect
	};
	Q_ENUM(StartPage_Mode)

	enum StartPage_Type {
		StartPage_Type_None,
		StartPage_Type_Brief_SidePanelClosed,
		StartPage_Type_Brief_SidePanelOpened,
		StartPage_Type_Overview,
		StartPage_Type_Levels_Tanks,
		StartPage_Type_Levels_Environment,
		StartPage_Type_BatteryList,
		StartPage_Type_Boat,
		StartPage_Type_Notifications,
		StartPage_Type_DeviceList,
	};
	Q_ENUM(StartPage_Type)

	enum ListItem_BottomContentSizeMode {
		ListItem_BottomContentSizeMode_Stretch,
		ListItem_BottomContentSizeMode_Compact
	};
	Q_ENUM(ListItem_BottomContentSizeMode)

	enum ListLink_Mode {
		ListLink_Mode_LinkButton,
		ListLink_Mode_QRCode
	};
	Q_ENUM(ListLink_Mode)

	enum ModificationChecks_Action {
		ModificationChecks_Action_Idle,
		ModificationChecks_Action_StartCheck,
		ModificationChecks_Action_SystemHooksEnable,
		ModificationChecks_Action_SystemHooksDisable
	};
	Q_ENUM(ModificationChecks_Action)

	enum ModificationChecks_FsModifiedState {
		ModificationChecks_FsModifiedState_Unknown  = -1,
		ModificationChecks_FsModifiedState_Clean    = 0,
		ModificationChecks_FsModifiedState_Modified = 1,
	};
	Q_ENUM(ModificationChecks_FsModifiedState)

	enum ModificationChecks_SystemHooksState {
		ModificationChecks_SystemHooksState_NonePresent         = 0b00000,
		ModificationChecks_SystemHooksState_RcLocalDisabled     = 0b00001,
		ModificationChecks_SystemHooksState_RcSLocalDisabled    = 0b00010,
		ModificationChecks_SystemHooksState_RcLocal             = 0b00100,
		ModificationChecks_SystemHooksState_RcSLocal            = 0b01000,
		ModificationChecks_SystemHooksState_HookLoadedAtStartup = 0b10000
	};
	Q_ENUM(ModificationChecks_SystemHooksState)

	enum MotorDriveGear {
		MotorDriveGear_Neutral,
		MotorDriveGear_Reverse,
		MotorDriveGear_Forward
	};
	Q_ENUM(MotorDriveGear)

	enum TailscaleConnectState {
		TailscaleConnectState_Initializing = 0,
		TailscaleConnectState_Backend_Starting = 1,
		TailscaleConnectState_Backend_Stopped = 2,
		TailscaleConnectState_Connection_Failed = 3,
		TailscaleConnectState_Stopped = 4,
		TailscaleConnectState_Logged_Out = 5,
		TailscaleConnectState_Wait_For_Response = 6,
		TailscaleConnectState_Wait_For_Login = 7,
		TailscaleConnectState_No_State = 8,
		TailscaleConnectState_Connection_Ok = 100
	};
	Q_ENUM(TailscaleConnectState)

	enum MicrogridMode {
		MicrogridMode_GridForming = 0,
		MicrogridMode_GridFollowing = 1,
		MicrogridMode_HybridDroop = 3
	};
	Q_ENUM(MicrogridMode)

	enum MicrogridExternalControl {
		MicrogridExternalControl_Standalone = 0,
		MicrogridExternalControl_EmsControl = 1,
	};
	Q_ENUM(MicrogridExternalControl)

	enum MicrogridError {
		MicrogridError_NoError = 0,
		MicrogridError_OutOfSync = 1,
		MicrogridError_WriteFailed = 2,
		MicrogridError_FminGreaterThanFmax = 3,
		MicrogridError_PminGreaterThanPmax = 4,
		MicrogridError_UminGreaterThanUmax = 5,
		MicrogridError_QminGreaterThanQmax = 6,
		MicrogridError_Q0OutOfRange = 7,
		MicrogridError_QMinOutOfRange = 8,
		MicrogridError_QMaxOutOfRange = 9,
		MicrogridError_UDroopOutOfRange = 10,
		MicrogridError_U0OutOfRange = 11,
		MicrogridError_P0OutOfRange = 12,
		MicrogridError_PMinOutOfRange = 13,
		MicrogridError_PMaxOutOfRange = 14,
		MicrogridError_F0OutOfRange = 15,
		MicrogridError_FDroopOutOfRange = 16,
		MicrogridError_PfFpMismatch = 17,
		MicrogridError_QuUqMismatch = 18,
	};
	Q_ENUM(MicrogridError)

	enum DynamicEss_Mode {
		DynamicEss_Mode_Off = 0,
		DynamicEss_Mode_Auto = 1,
		DynamicEss_Mode_Buy = 2,
		DynamicEss_Mode_Sell = 3,
		DynamicEss_Mode_NodeRed = 4
	};
	Q_ENUM(DynamicEss_Mode)

	enum DynamicEss_ReactiveStrategy {
		DynamicEss_ReactiveStrategy_ScheduledSelfConsume = 1,
		DynamicEss_ReactiveStrategy_ScheduledChargeAllowGrid = 2,
		DynamicEss_ReactiveStrategy_ScheduledChargeEnhanced = 3,
		DynamicEss_ReactiveStrategy_SelfConsumeAcceptCharge = 4,
		DynamicEss_ReactiveStrategy_IdleScheduledFeedIn = 5,
		DynamicEss_ReactiveStrategy_ScheduledDischarge = 6,
		DynamicEss_ReactiveStrategy_SelfConsumeAcceptDischarge = 7,
		DynamicEss_ReactiveStrategy_IdleMaintainSurplus = 8,
		DynamicEss_ReactiveStrategy_IdleMaintainTargetSoc = 9,
		DynamicEss_ReactiveStrategy_ScheduledChargeSmoothTransition = 10,
		DynamicEss_ReactiveStrategy_ScheduledChargeFeedIn = 11,
		DynamicEss_ReactiveStrategy_ScheduledChargeNoGrid = 12,
		DynamicEss_ReactiveStrategy_ScheduledMinimumDischarge = 13,
		DynamicEss_ReactiveStrategy_SelfConsumeNoGrid = 14,
		DynamicEss_ReactiveStrategy_IdleNoOpportunity = 15,
		DynamicEss_ReactiveStrategy_UnscheduledChargeCatchupTargetSoc = 16,
		DynamicEss_ReactiveStrategy_SelfConsumeIncreasedDischarge = 17,
		DynamicEss_ReactiveStrategy_KeepBatteryCharged = 18,
		DynamicEss_ReactiveStrategy_ScheduledDischargeSmoothTransition = 19,
		DynamicEss_ReactiveStrategy_SelfConsumeAcceptBelowTargetSoc = 20,
		DynamicEss_ReactiveStrategy_IdleNoDischargeOpportunity = 21,
		DynamicEss_ReactiveStrategy_ControlledDischargeEvcs = 22,
		DynamicEss_ReactiveStrategy_ChargeToMinSoc = 23,
		DynamicEss_ReactiveStrategy_ErrorCode = 90,
		DynamicEss_ReactiveStrategy_SelfConsumeInvalidTargetSoc = 91,
		DynamicEss_ReactiveStrategy_DessDisabled = 92,
		DynamicEss_ReactiveStrategy_SelfConsumeUnexpectedException = 93,
		DynamicEss_ReactiveStrategy_SelfConsumeFaultyChargeRate = 94,
		DynamicEss_ReactiveStrategy_UnknownOperatingMode = 95,
		DynamicEss_ReactiveStrategy_EssLowSoc = 96,
		DynamicEss_ReactiveStrategy_SelfConsumeUnmappedState = 97,
		DynamicEss_ReactiveStrategy_SelfConsumeUnpredicted = 98,
		DynamicEss_ReactiveStrategy_NoWindow = 99
	};
	Q_ENUM(DynamicEss_ReactiveStrategy)

	enum DynamicEss_ErrorCode {
		DynamicEss_ErrorCode_NoError = 0,
		DynamicEss_ErrorCode_NoEss = 1,
		DynamicEss_ErrorCode_EssMode = 2,
		DynamicEss_ErrorCode_NoMatchingSchedule = 3,
		DynamicEss_ErrorCode_SocLow = 4,
		DynamicEss_ErrorCode_BatteryCapacityUnset = 5,
		DynamicEss_ErrorCode_DessDisabled = 6,
		DynamicEss_ErrorCode_ChargeControlNotAcquired = 7
	};
	Q_ENUM(DynamicEss_ErrorCode)

	enum ElectricalPowerDisplay {
		ElectricalPowerDisplay_PreferWatts,
		ElectricalPowerDisplay_PreferAmps,
		ElectricalPowerDisplay_Mixed,
	};
	Q_ENUM(ElectricalPowerDisplay)

	enum ElectricalQuantity_Source {
		ElectricalQuantity_Source_Any,
		ElectricalQuantity_Source_Ac,
		ElectricalQuantity_Source_AcInputOnly,
		ElectricalQuantity_Source_Dc,
	};
	Q_ENUM(ElectricalQuantity_Source)

	enum EmergencyCharge_Control {
		EmergencyCharge_Control_NotAvailable = 0,
		EmergencyCharge_Control_Available = 2,
		EmergencyCharge_Control_Charging = 3,
	};
	Q_ENUM(EmergencyCharge_Control)

	enum WeatherCondition {
		WeatherCondition_Unknown = 0,
		WeatherCondition_ClearDay = 1,
		WeatherCondition_PartiallyCloudyDay = 2,
		WeatherCondition_CloudyDay = 3,
		WeatherCondition_CloudsDay = 4,
		WeatherCondition_ShowerRainDay = 9,
		WeatherCondition_CloudyWithRainDay = 10,
		WeatherCondition_ThunderstormWithRainDay = 11,
		WeatherCondition_SnowDay = 13,
		WeatherCondition_FogDay = 50,
		WeatherCondition_ClearNight = 101,
		WeatherCondition_PartiallyCloudyNight = 102,
		WeatherCondition_CloudyNight = 103,
		WeatherCondition_CloudsNight = 104,
		WeatherCondition_ShowerRainNight = 109,
		WeatherCondition_CloudyWithRainNight = 110,
		WeatherCondition_ThunderstormWithRainNight = 111,
		WeatherCondition_SnowNight = 113,
		WeatherCondition_FogNight = 150
	};
	Q_ENUM(WeatherCondition)

	// com.victronenergy.extensionmanager /Mode
	enum ExtensionManager_Mode {
		ExtensionManager_Mode_Normal = 1,
		ExtensionManager_Mode_SafeMode = 2, // apps can only be removed
		ExtensionManager_Mode_Locked = 3 // apps cannot be added, updated or removed
	};
	Q_ENUM(ExtensionManager_Mode)

	// The bits of com.victronenergy.extensionmanager /GxApps/<AppId>/Components and
	// /GxPartnerPack/<AppId>/Components
	enum ExtensionManager_Component {
		ExtensionManager_Component_GuiV2 = 1,
		ExtensionManager_Component_Branding = 2,
		ExtensionManager_Component_SshKey = 4,
		ExtensionManager_Component_Logo = 8 // the installer's logo and details
	};
	Q_ENUM(ExtensionManager_Component)

	// com.victronenergy.extensionmanager /FileExchange/Session/State
	enum FileExchange_State {
		FileExchange_State_Idle = 0,
		FileExchange_State_Preparing = 1,
		FileExchange_State_Waiting = 2,
		FileExchange_State_Receiving = 3,
		FileExchange_State_Review = 4,
		FileExchange_State_Processing = 5,
		FileExchange_State_Validating = 6,
		FileExchange_State_Complete = 7,
		FileExchange_State_Failed = 8,
		FileExchange_State_Cancelled = 9
	};
	Q_ENUM(FileExchange_State)

	// com.victronenergy.extensionmanager /FileExchange/Actions/<key>/UnavailableReason
	enum FileExchange_UnavailableReason {
		FileExchange_UnavailableReason_None = 0,
		FileExchange_UnavailableReason_BackendUnavailable = 2 // no storage for apps
	};
	Q_ENUM(FileExchange_UnavailableReason)

	// The error codes of venus-extension-manager, in /FileExchange/Session/ErrorCode and in the
	// replies to file exchange requests.
	enum ExtensionManager_Error {
		ExtensionManager_Error_None = 0,
		ExtensionManager_Error_Busy = 100,
		ExtensionManager_Error_InvalidState = 101,
		ExtensionManager_Error_InvalidValue = 102,
		ExtensionManager_Error_InvalidRequest = 103,
		ExtensionManager_Error_RequestTooLarge = 104,
		ExtensionManager_Error_SessionMismatch = 106,
		ExtensionManager_Error_UnsupportedCommand = 107,
		ExtensionManager_Error_UnknownAction = 108,
		ExtensionManager_Error_ActionUnavailable = 109,
		ExtensionManager_Error_Expired = 202,
		ExtensionManager_Error_IncompleteBody = 205,
		ExtensionManager_Error_InvalidParameters = 306,
		ExtensionManager_Error_InvalidArchive = 310,
		ExtensionManager_Error_UnsafeStructure = 311,
		ExtensionManager_Error_ChecksumCatalogueMissing = 312,
		ExtensionManager_Error_ChecksumCatalogueInvalid = 313,
		ExtensionManager_Error_ChecksumCoverageInvalid = 314,
		ExtensionManager_Error_ChecksumMismatch = 315,
		ExtensionManager_Error_ManifestMissing = 316,
		ExtensionManager_Error_ManifestInvalid = 317,
		ExtensionManager_Error_UnsupportedSchemaVersion = 318,
		ExtensionManager_Error_ComponentMissing = 319,
		ExtensionManager_Error_ComponentInvalid = 320,
		ExtensionManager_Error_UnknownComponent = 321,
		ExtensionManager_Error_UnknownFileType = 322, // not a .gx-app or .gx-partner-pack file
		ExtensionManager_Error_AlreadyInstalled = 330,
		ExtensionManager_Error_NameMismatch = 331,
		ExtensionManager_Error_SameVersion = 332,
		ExtensionManager_Error_OlderVersion = 333,
		ExtensionManager_Error_NotFound = 335,
		ExtensionManager_Error_Corrupt = 336,
		ExtensionManager_Error_VenusOsTooOld = 337,
		ExtensionManager_Error_NoStorage = 400,
		ExtensionManager_Error_NoSettings = 402,
		ExtensionManager_Error_UnsupportedFilesystem = 403,
		ExtensionManager_Error_SafeMode = 404,
		ExtensionManager_Error_ChangeInProgress = 405,
		ExtensionManager_Error_SetupFailed = 406,
		ExtensionManager_Error_NoSpace = 500,
		ExtensionManager_Error_IoError = 502,
		ExtensionManager_Error_NotWritable = 503,
		ExtensionManager_Error_Internal = 505,
		ExtensionManager_Error_ServiceUnavailable = 600,
		ExtensionManager_Error_UnknownOutcome = 601
	};
	Q_ENUM(ExtensionManager_Error)

	Q_INVOKABLE QString statusText_off() const;
	Q_INVOKABLE QString statusText_unknown() const;

	// Returns the text for an ExtensionManager_Error. Returns an empty string for ExtensionManager_Error_None,
	// and for a code that is not an ExtensionManager_Error.
	Q_INVOKABLE QString extensionManager_errorToText(int error) const;

	Q_INVOKABLE QString battery_modeToText(Battery_Mode mode) const;
	Q_INVOKABLE Battery_Mode battery_modeFromPower(qreal power) const;
	Q_INVOKABLE QString battery_iconFromMode(Battery_Mode mode) const;
	Q_INVOKABLE QString battery_statusToText(Battery_Status status) const;

	Q_INVOKABLE QString cardinalDirectionToShortText(CardinalDirection direction) const;

	Q_INVOKABLE DcMeter_Type dcMeter_type(const QString &serviceType, int monitorMode) const;
	Q_INVOKABLE QString dcMeter_typeToText(DcMeter_Type type) const;
	Q_INVOKABLE QString dcMeter_iconForType(DcMeter_Type type) const;
	Q_INVOKABLE QString dcMeter_iconForMultipleTypes() const;

	Q_INVOKABLE QString digitalInput_typeToText(DigitalInput_Type type) const;
	Q_INVOKABLE QString digitalInput_stateToText(DigitalInput_State state) const;

	Q_INVOKABLE QString inverter_stateToText(System_State state) const;
	Q_INVOKABLE QString pvInverter_statusCodeToText(PvInverter_StatusCode statusCode) const;
	Q_INVOKABLE QString solarCharger_stateToText(SolarCharger_State state) const;

	Q_INVOKABLE QString switch_deviceStateToText(Switch_DeviceState value) const;
	Q_INVOKABLE QString genericInput_typeToText(GenericInput_Type value) const;
	Q_INVOKABLE QString genericInput_statusToText(GenericInput_Status value) const;
	Q_INVOKABLE QString switchableOutput_typeToText(SwitchableOutput_Type value, const QString &channelId = QString()) const;
	Q_INVOKABLE QString switchableOutput_functionToText(SwitchableOutput_Function value) const;
	Q_INVOKABLE QString switchableOutput_statusToText(SwitchableOutput_Status value, SwitchableOutput_Type type) const;
	// Translates reserved "/keyword" entries of an IO channel /Settings/Labels value (e.g. "/low"),
	// returns any other label unchanged.
	Q_INVOKABLE QString ioChannel_labelToText(const QString &label) const;

	Q_INVOKABLE QString microgridModeToText(MicrogridMode mode, MicrogridExternalControl control) const;
	Q_INVOKABLE QString microgrid_errorToText(MicrogridError error) const;

	Q_INVOKABLE QString dynamicEss_reactiveStrategyToText(int strategy) const;
	Q_INVOKABLE QString dynamicEss_errorToText(DynamicEss_ErrorCode error) const;
	Q_INVOKABLE QString dynamicEss_errorHint(DynamicEss_ErrorCode error, DynamicEss_Mode mode) const;

	Q_INVOKABLE QString system_stateToText(System_State state) const;

	Q_INVOKABLE QString tank_fluidTypeToText(Tank_Type type) const;

	Q_INVOKABLE QString temperature_typeToText(Temperature_DeviceType type) const;

	Q_INVOKABLE QString weather_conditionToText(WeatherCondition condition) const;
	Q_INVOKABLE QString weather_conditionToIcon(WeatherCondition condition) const;

	static Enums* create(QQmlEngine *engine = nullptr, QJSEngine *jsEngine = nullptr);
};

}
}

Q_DECLARE_OPERATORS_FOR_FLAGS(Victron::VenusOS::Enums::OnboardingStateFlag)
Q_DECLARE_OPERATORS_FOR_FLAGS(Victron::VenusOS::Enums::IOChannel_ShowUIFlag)

#endif // VICTRON_VENUSOS_GUI_V2_ENUMS_H

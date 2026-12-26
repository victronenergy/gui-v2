# Architecture

## Table of contents

- [Overview](#overview)
- [Backend data layer](#backend-data-layer)
- [Singleton architecture](#singleton-architecture)
- [Data manager](#data-manager)
- [Application and UI structure](#application-and-ui-structure)
- [UI component organization](#ui-component-organization)
- [Theme system](#theme-system)
- [Build variants](#build-variants)
- [Mock system](#mock-system)
- [GUI plugins](#gui-plugins)
- [Translations](#translations)
- [Unit tests](#unit-tests)
- [Visual regression tests](#visual-regression-tests)
- [Key patterns](#key-patterns)

## Overview

gui-v2 is a Qt6/QML application that serves as the UI for Victron Energy Venus OS devices. It runs natively on GX hardware (ARM), and as a desktop application for development. The WebAssembly build can be loaded in a web browser from the Cerbo GX via the local LAN, or from VRM via the Internet. The same build can be loaded inside VictronConnect, from the Cerbo GX directly or from VRM via the Internet. The application displays real-time energy system data (solar, battery, AC inputs, tanks, etc.) and provides device configuration.

## Backend data layer

### VeQItem tree

The `src/veutil/` git submodule provides the core data abstraction. All Venus OS data is organized as a hierarchical tree of `VeQItem` objects (defined in `veutil/inc/veutil/qt/ve_qitem.hpp`). Each `VeQItem` has a UID path, a value, min/max bounds, and change notifications.

The tree is populated by a **producer** — one of three backends selected at startup:

| Backend | Producer Class | UID Prefix | When Used |
|---------|---------------|------------|-----------|
| D-Bus | `VeQItemDbusProducer` | `dbus/` | Running on GX hardware |
| MQTT | `VeQItemMqttProducer` | `mqtt/` | WASM/browser via WebSocket |
| Mock | `VeQItemMockProducer` | `mock/` | Desktop development/testing |

### VeQuickItem (QML binding)

`VeQuickItem` (`veutil/inc/veutil/qt/ve_quick_item.hpp`) is the QML element that binds to a single VeQItem by UID path. It exposes `value`, `valid`, `min`, `max`, `uid` properties with change signals. This is the primary way QML code reads and writes Venus OS data:

```qml
VeQuickItem {
    uid: BackendConnection.serviceUidForType("system") + "/Dc/Battery/Voltage"
    // value, valid, min, max are all reactive properties
}
```

### Service UID format

Service UIDs differ by backend:
- **D-Bus**: `dbus/com.victronenergy.<serviceType>[.suffix]/<path>` (e.g. `dbus/com.victronenergy.solarcharger.ttyO1/Dc/0/Voltage`)
- **MQTT**: `mqtt/<serviceType>/<deviceInstance>/<path>` (e.g. `mqtt/solarcharger/255/Dc/0/Voltage`)
- **Mock**: `mock/com.victronenergy.<serviceType>[.suffix]/<path>`

`BackendConnection.uidPrefix()` returns the appropriate prefix for the current backend.

### BackendConnection singleton

`BackendConnection` (C++, `QML_SINGLETON`, not part of veutil) manages the lifecycle of the active producer. It provides:
- Connection state machine (`Idle → Connecting → Connected → Initializing → Ready`)
- `serviceUidForType(type)` / `serviceUidFromName(name, instance)` — UID construction helpers
- VRM portal authentication (MQTT over WebSocket to VRM cloud)
- Heartbeat monitoring for WASM connections

## Singleton architecture

The application uses several C++ singletons exposed to QML via `QML_SINGLETON`:

| Singleton | File | Purpose |
|-----------|------|---------|
| `BackendConnection` | `src/backendconnection.h` | Backend connectivity and UID resolution |
| `AllServicesModel` | `src/allservicesmodel.h` | Model of all discovered services |
| `AllDevicesModel` | `src/alldevicesmodel.h` | Model of all valid device-type services |
| `VenusOS` (Enums) | `src/enums.h` | All application enums (tank types, unit types, states, etc.) |
| `Theme` | `src/theme.h` | Generated theme values (colors, geometry, fonts, animations) |
| `UiConfig` | `src/uiconfig.h` | UI configuration (splash screen, animation, visibility) |
| `ScreenBlanker` | `src/screenblanker.h` | Display timeout/blanking |
| `MockManager` | `src/mockmanager.h` | Mock data manipulation (development only) |
| `GuiPluginLoader` | `src/guiplugins.h` | Third-party plugin integration |
| `Units` | `src/units.h` | Unit conversion and formatting |

Additionally, the QML-side `Global` singleton (`Global.qml`, pragma Singleton) holds references to all major UI and data components.

### Global singleton (QML)

`Global.qml` is the central registry for shared application state. Key properties:

```
Global.main              → Main.qml (the Window)
Global.pageManager       → PageManager navigation controller
Global.mainView          → MainView.qml (root visual container)
Global.dialogLayer       → DialogLayer for modal dialogs
Global.notificationLayer → NotificationLayer for toast/alarm UI

// Data sources (set by DataManager children)
Global.acInputs          → AcInputs.qml
Global.dcInputs          → DcInputs.qml
Global.solarInputs       → SolarInputs.qml
Global.tanks             → Tanks.qml
Global.system            → System.qml
Global.systemSettings    → SystemSettings.qml
Global.inverterChargers  → InverterChargers.qml
Global.generators        → Generators.qml
Global.evChargers        → EvChargers.qml
Global.notifications     → Notifications.qml
Global.switches          → Switches.qml
Global.environmentInputs → EnvironmentInputs.qml
Global.venusPlatform     → VenusPlatform.qml

// State
Global.backendReady      → true when BackendConnection is Ready
Global.dataManagerLoaded  → true when all data sources initialized
Global.allPagesLoaded     → true when swipe view pages are loaded
Global.pagePreloadComplete → true when splash PagePreloader has finished (fail-open splash gate, not compile-success)
Global.startupPhase       → informative, derived VenusOS.Startup_Phase (LoadingBackend/LoadingData/LoadingUi/Splash/Running); describes the boot, does not drive it
```

## Data manager

`data/DataManager.qml` instantiates all data source objects. Each data source (e.g. `AcInputs`, `Tanks`, `System`) is a QtObject that:
1. Creates `VeQuickItem` bindings to read Venus OS paths
2. Creates `FilteredDeviceModel` or `FilteredServiceModel` instances to track devices
3. Registers itself on the `Global` singleton (e.g. `Component.onCompleted: Global.tanks = root`)

The DataManager waits until all data objects are created AND `BackendConnection` reaches `Ready` state before setting `Global.dataManagerLoaded = true`.

### Device discovery

1. `AllServicesModel` listens to the backend producer for new service items
2. `AllDevicesModel` wraps each service as a `Device` object (with `serviceUid`, `deviceInstance`, `productName`, etc.)
3. `FilteredDeviceModel` provides sorted/filtered views over `AllDevicesModel` based on `serviceTypes` and optional child value filters
4. `FilteredServiceModel` provides similar filtering directly over `AllServicesModel` (service UIDs only, no device objects)

## Application and UI structure

### Application startup sequence

```
Main.qml (Window)
  ├─ Splash screen is shown
  ├─ BackendConnection initializes producer
  ├─ DataManager loads (creates all data source objects)
  ├─ Global.dataManagerLoaded = true
  ├─ ApplicationContent.qml loads
  │   └─ MainView.qml loads SwipeView pages
  ├─ Global.allPagesLoaded = true
  ├─ PagePreloader compiles overview drill-down and overlay page types
  └─ SplashSequence reaches Hidden → splash screen hidden
```

`Global.startupPhase` is an informative, read-only `VenusOS.Startup_Phase` derived from the flags above (`LoadingBackend` → `LoadingData` → `LoadingUi` → `Splash` → `Running`). It is a single property to answer "what is the application doing right now"; it describes the boot but does not drive it (the loaders in `Main.qml` remain the authority). `SplashSequence`'s `Splash_Phase` is the sub-state machine while `startupPhase` is `Startup_Phase_Splash`.

`SplashSequence` is the splash phase machine (`VenusOS.Splash_Phase`): Waiting, HidingProgress, FadingLogo, PlayingGauge, WaitingForPreload, FadingOut, Hidden. `SplashView` only starts the animation for the current phase and reports when that step finishes. A report made from inside a phase change, such as a step that had already finished when its phase started, takes effect as soon as that change has finished. Wasm skips the animation by default: once pages are loaded and the animation is off, the phase goes straight to Hidden. Welcome onboarding is the exception: `SplashView` forces the animation on when the welcome view loads, and `welcomeActive` holds the sequence in Waiting (including rolling back a later phase) until onboarding finishes. `--skip-splash` hides the splash immediately and does not run the sequence. A UI rebuild that clears `allPagesLoaded` or `dataManagerLoaded` returns an in-progress sequence to Waiting.

`PagePreloader` compiles (does not instantiate) the Overview widget drill-down pages, the Brief side panel / Control / Switch overlay pages, and the first-level Settings pages while the splash GIF is playing. First open of those pages then skips QML compilation. It runs only while the splash animation is visible. UI tests skip it by default (`skipCompile` when `UiTest` is configured) so that `benchmark/pages` still measures cold compile. Isolated unit tests inject a short URL list and override `skipCompile`, `timeoutMs`, and `compileOnActive` to cover compile, bad URLs, and timeout without enabling preload for other UI tests. Splash fade-out waits until the gauge intro has paused and `Global.pagePreloadComplete` is true. That flag is a completion/fail-open gate: it is also set when compile is skipped, after a timeout, and after a list that included compile failures. It does not guarantee that the drill-down types were compiled.

`PageStack.pushPage()` compiles with synchronous `Qt.createComponent()` and instantiates with `createObject()` before the fake x-slide. `CardViewLoader` and the Brief side-panel `Loader` are also synchronous (`asynchronous: false` on the side panel). `MainView.allowPageAnimations` is false only while the PageStack is transitioning or the main SwipeView is flicking (and while geometry is adjusting), not while those trees are being built. In-page animations resume when the slide is idle.

### UI navigation structure

```
Main.qml (Window)
└─ ApplicationContent.qml
   ├─ MainView
   │   ├─ StatusBar (top)
   │   ├─ SwipeView (main content, horizontal swipe between pages)
   │   │   ├─ BriefPage        — summary gauges
   │   │   ├─ OverviewPage     — energy flow diagram with widgets
   │   │   ├─ LevelsPage       — tanks and environment (conditional)
   │   │   ├─ NotificationsPage - list of notifications (alarms, warnings, infos)
   │   │   ├─ SettingsPage     — list navigation to sub-pages of application settings
   │   │   └─ (BoatPage)       — marine mode (conditional)
   │   ├─ NavBar (bottom navigation bar)
   │   ├─ PageStack (drill-down pages, slide in from right over the top of current view)
   │   └─ CardViewLoader (control cards overlay, triggered from StatusBar)
   ├─ DialogLayer (modal dialogs)
   └─ NotificationLayer (toast notifications, alarm banners)
```

### PageManager

`PageManager.qml` orchestrates navigation:
- `pushPage(url, properties)` — push a sub-page onto the PageStack
- `popPage()` / `popAllPages()` — navigate back
- `goToStartPage()` — navigate to user-configured start page
- Manages idle mode transitions (hide NavBar, full-screen page)

### Opening a device page

To open the page for a device, call `Global.openDevicePage(serviceUid, properties)` rather than calling `pushPage()` with a hardcoded url. This pushes `pages/settings/devicelist/DevicePage_<service-type>.qml` for the service type of the uid, setting its `serviceUid` to the given uid; other `properties` are passed through to the page. It returns the pushed page, or `null` if the page could not be pushed.

When adding a page for a new service type, name it `DevicePage_<service-type>.qml` and put it in `pages/settings/devicelist/`, similar to the `DeviceListDelegate_<service-type>.qml` files. If several service types share a page, add a `DevicePage_<service-type>.qml` file for each that just declares the shared page type (e.g. `DevicePage_grid.qml` declares `PageAcIn {}`). The visual regression tests find the pages that `openDevicePage()` may push by listing these files.

### PageStack

`components/PageStack.qml` (extends StackView) handles drill-down navigation with slide animations. `animationDuration` follows `Global.animationEnabled`, not `MainView.allowPageAnimations` (the latter is false while the stack is busy, which would skip the first fake x-slide). Used for:
- Overview widget drill-downs (e.g. clicking Battery widget → battery detail page)
- Settings sub-pages (e.g. Settings → Display → Brightness)

### SwipeViewPage

Each main page extends `SwipeViewPage.qml` which provides:
- `title`, `iconSource`, `url` — for NavBar display
- `topLeftButton` / `topRightButton` — StatusBar button configuration
- `fullScreenWhenIdle` — whether page expands when inactive

## UI component organization

### Component layers

```
components/
├── controls/        — Button, Switch, Slider, SpinBox, TextField, etc.
├── listitems/
│   ├── core/        — ListItem, ListSwitch, ListNavigation, ListSpinBox, etc.
│   └── (domain)     — ListCurrentLimitButton, ListFirmwareVersion, etc.
├── dialogs/         — ModalDialog and domain-specific dialogs
├── widgets/         — Overview page energy flow widgets (BatteryWidget, SolarYieldWidget, etc.)
├── switches/        — Toggle switch variants
├── shaders/         — GLSL shader effects
└── (top-level)      — Page.qml, QuantityLabel.qml, NavBar.qml, StatusBar.qml, etc.
```

### Page base type

All pages must extend `components/Page.qml` (a FocusScope):
- `title: string` — displayed as plain text in StatusBar breadcrumbs
- `isCurrentPage: bool` — true when this page is visible
- `animationEnabled: bool` — tracks whether animations should run
- `topLeftButton` / `topRightButton` — configure StatusBar buttons
- `tryPop: function` — optional guard called before page is popped

The `__is_venus_gui_page__` readonly property allows child components to detect they are inside a Page.

### List items

Settings pages are built using list item components from `components/listitems/`. See [Device and System Settings](.github/device-settings.md) for full details on the component hierarchy, access level system, and data binding patterns.

Core types (in `components/listitems/core/`):
- `ListItem` — base list row with left label and right content area
- `ListNavigation` — list row that pushes a sub-page when clicked
- `ListSwitch` — list row with a toggle switch
- `ListSpinBox` — list row with a numeric spinner
- `ListRadioButtonGroup` — list row with radio options
- `ListTextField` — list row with text input
- `ListQuantity` — list row showing a formatted quantity (value + unit)

Many list items have a `dataItem.uid` property to bind directly to a VeQuickItem path.

### Overview widgets

The Overview page displays an energy flow diagram with `OverviewWidget` components from `components/widgets/`:
- `BatteryWidget`, `SolarYieldWidget`, `AcInputWidget`, `DcLoadsWidget`, etc.
- In landscape layout, widgets are connected by `WidgetConnector` which draws animated power flow lines between widgets; in portrait layout, the power flow connections are visualised by `OverviewEnergyIndicator`.
- Widget visibility depends on which devices are present on the system

## Theme system

Theme values are defined in JSON files:
```
themes/
├── color/       — Dark.json, Light.json, ColorDesign.json
├── geometry/    — screen dimensions, margins, sizes per screen variant
├── animation/   — durations, easing curves
└── typography/  — font sizes, weights
```

`tools/themeparser.py` generates `src/themeobjects.h` at build time, creating the `Theme` C++ singleton with all properties accessible in QML as `Theme.color_*`, `Theme.geometry_*`, `Theme.animation_*`, `Theme.font_*`.

A value that names another key is an alias. In `Dark.json` / `Light.json`, an alias of another color scheme key reads that key's computed value (`color_button` is `color_brand`), so it follows that key's custom branding. Any other alias, for example of a `ColorDesign.json` palette color or a geometry key, is copied in as a literal. Aliases may be chained.

A color scheme value can also be a function call, such as `dim(color_red)`. The functions are listed and described in `tools/themeparser.py`, and implemented in `src/colorderivation.h`. The generated `Theme` computes every color scheme value whenever the custom branding or the color scheme changes, so all of them follow the custom branding.

The theme supports multiple screen sizes (FiveInch, SevenInch, Portrait) with geometry values that adapt accordingly.

See [Design system](design-system.md) for how a custom branding changes the colors, which colors to use, the cases where a palette color is allowed, how to add a color key, and how to color images.

### Custom branding

Victron's own look is a `Branding` object, `VictronBranding.qml`. `Main.qml` adds it with `Theme.addBranding()` before showing the splash screen. The palette is not resolved until that object has been added. A custom branding plugin (see [GUI plugins](#gui-plugins)) can override the same values: ten colors (`color_brand`, `color_success`, `color_warning`, `color_critical`, `color_info`, `color_background_primary`, `color_background_secondary`, `color_background_page`, `color_font_primary` and `color_font_secondary`), `light_mode_background_factor`, the font families, and the splash logos.
- `GuiPluginLoader` enables at most one custom branding plugin: the first plugin, in load order, whose `Branding` file gives a valid `Branding` object. Plugins are loaded by directory path, then by file name, and not by plugin name. The loader creates that object once, copies the values that it sets into a `BrandingData` struct, and destroys the object, so no plugin binding stays alive. Those values are given to `Theme::setPluginBranding()` and applied after Victron's Branding. A property the plugin does not set keeps Victron's value, except that `light_mode_background_factor` is used only from the Branding whose `color_background_primary` is used, and `color_background_secondary` and `color_background_page` only from that Branding or a later one (see `ColorDerivation::resolveBrandingColors()`).
- A later plugin that has a custom branding integration is not enabled. The GUI logs `Refusing to enable branding plugin <name> as a prior branding plugin is already enabled`. A Branding file that cannot be loaded does not count as enabled, so the next custom branding plugin can be used.
- The Branding colors are the Dark scheme's colors, whatever their lightness. The Light scheme's colors are computed from them: the brand and status colors are kept; `color_background_primary` and `color_background_secondary` have their lightness inverted (scaled by `light_mode_background_factor`); `color_font_primary` has its lightness inverted and is moved 15% toward the background; and the page background is computed from those. A color that an entry does not set is taken from an earlier entry, or is computed from the colors that are set. `Theme` logs a warning if a plugin's `color_font_primary` has too little contrast on `color_background_primary`.
- All other color scheme values are computed from these ten colors (see [Theme system](#theme-system)), so they follow the custom branding.
- `Theme.font_family` and `Theme.quantity_font_family` come from the same list: Victron's families, unless the custom branding plugin sets them. An empty `Theme.font_family` means the current language's font. A language that has its own font keeps it. A plugin family is not used for a language that it does not cover. A plugin that sets either family must list, in that same plugin, a font file that registers it. A family from another plugin, or only installed on the device, is not used: that plugin's custom branding integration is ignored.
- `Theme.splash_logo_icon` and `Theme.splash_logo_text` come from the same list. With no custom branding plugin, `SplashView` draws Victron's files in their design colors: white in Dark; in Light, a blue icon and a black wordmark. A custom branding plugin tints the logos with the splash colors (the scheme's main text color), including a Victron file it did not replace, unless `splash_logo_*_preserve_colors` is set.
- `Theme.splash_gauge_animation` and `Theme.splash_gauge_animation_light` come from the same list. `SplashView` plays the light file in the Light scheme when it is set, otherwise the dark file, at the file's own size, to its last frame. If that file is also unset, Victron's size-specific animation is used, which pauses at a fixed frame.
- Every change to the custom branding or to the color scheme emits `Theme.themeValuesChanged`, which is the NOTIFY signal of the affected properties.

With no custom branding plugin installed, the values are Victron's, from `VictronBranding.qml`.

## Build variants

Three compile-time defines control platform-specific code:

| Define | Condition | Characteristics |
|--------|-----------|-----------------|
| `VENUS_DESKTOP_BUILD` | Native architecture match | Mock data, tests enabled, loads QML from resources (or filesystem when installed) |
| `VENUS_WEBASSEMBLY_BUILD` | Emscripten target | MQTT via WebSockets, no D-Bus, WASM VKB handling |
| `VENUS_GX_BUILD` | ARM cross-compile | D-Bus backend, loads QML from filesystem (allows modding), hardware screen blanker |

`UrlInterceptor` rewrites `qrc:/` QML paths to filesystem paths so that QML files can be edited without rebuilding. On GX builds this is always active; on desktop builds it activates automatically when the application has been installed (i.e. a `Victron/` directory exists next to the executable). When running directly from the build directory, QML is loaded from compiled-in resources as usual.

### Desktop installation

Desktop builds define `cmake install` rules so that `cmake --install` deploys the executable and QML source files. On Windows and macOS, `qt_generate_deploy_app_script()` runs as a post-install step to copy required Qt runtime libraries and QML modules alongside the executable. The MSVC compiler runtime is **not** included (`NO_COMPILER_RUNTIME`) because desktop installs are intended for developer machines that already have it.

## Mock system

For desktop development, the mock system provides simulated data. Run with `--mock` to use the mock backend. Configurations such as `maximal` and `minimal` select which devices are simulated.

- `VeQItemMockProducer` — in-memory VeQItem tree (no D-Bus/MQTT needed)
- `MockManager` (C++ singleton) — loads `data/mock/conf/*.json` and owns the animation runtime
- `data/mock/MockSetup.qml` — instantiates domain-specific mock implementations
- `data/mock/*Impl.qml` — configure animators and calculators. Periodic animation owned by those types is not advanced in the Impl files; some Impl files still update other values from their own timers or `valueChanged` handlers
- `data/mock/conf/` — JSON configuration files defining mock device setups
- `src/mockanimators.h` — QML types `MockDataRandomizer`, `MockDataRangeAnimator`, `MockDataToggler`, and `MockDataStepper`
- `src/mockconsumptioncalculator.h` — QML types `MockConsumptionCalculator` and `MockPhaseSumCalculator`

When adding or changing a mock implementation:

- For a value that changes periodically, use a type from `src/mockanimators.h`. `MockDataRandomizer` sets a value to a random value near its current value, within the specified deltas. `MockDataRangeAnimator` moves a value up to a maximum, down to a minimum, and repeats. `MockDataStepper` adds a fixed step on each tick, e.g. for generator runtime. `MockDataToggler` switches a value between two values.
- Bind an animator's `active` to `Global.mainView && Global.mainView.mainViewVisible`, plus any condition the value depends on, e.g. that the generator is running. The animator then stops while the splash screen is showing or the WebAssembly browser tab is hidden. Do not add `MockManager.timersActive`, because the animator's timer already runs only when both flags are true.
- Use a QML `Timer` that calls `setValue()` periodically only when none of these types fits. For example, the air quality sensor in `TemperaturesImpl.qml` steps through a fixed list of linked values. The `Timer`'s `running` must include `MockManager.timersActive`, so that it stops when the mock timers are off, as they are in a UI test unless the test sets `MockTimersActive`.
- A QML `Timer` is fine for a response to a user action that stops by itself, e.g. setting `/RedetectSystem` back to 0 one second after it is set to 1 (`InverterChargersImpl.qml`), or the firmware install progress (`FirmwareImpl.qml`).
- For a value calculated from animated values, use the derived-value properties of `MockDataRandomizer` or `MockDataRangeAnimator` (described below), `MockConsumptionCalculator` for AC consumption, or `MockPhaseSumCalculator` for per-phase power and current totals over a set of services. Calculate it in a QML change handler only when none of these fits, e.g. a total over a set of DC services.

Animator timers and derived-value calculation run in C++ on the GUI thread. The calculation is cheap. Applying a whole tick's `setValue()` calls in one turn freezes the overview, because each `setValue()` runs bindings that take several milliseconds. The GUI applies one queued value at a time, then returns so the window can paint. Each animator starts at a deterministic offset inside its interval.

- `MockTimerWorker` (`src/mocktimerworker.cpp`) owns the timers. It calculates randomizer, range, toggler, and stepper updates, plus AC phase sums and AC consumption. It does not keep a queue of values. A tick reads a value staged earlier in the same turn, otherwise a value still waiting to be applied, otherwise the producer. The tick is staged before any signal from that tick. A range animator publishes its initial step direction when it completes. A step-size change before the first reversal updates that direction. An unavailable step is NaN, and that NaN matches a later step-size change, so the resolved step replaces it. An explicit `actualStepSizes` assignment is kept. A reversal carries the new step sizes and the revision from that calculation. The animator assigns that vector directly and does not call `setActualStepSizes()`. Assigning `actualStepSizes` uses a newer revision, so a reversal already queued cannot put the old direction back.
- `MockManager.setValue()` and `VeQuickItem.setValue()` write the producer immediately. The tick that wrote that uid is dropped, including values calculated from it. That includes outputs already queued for apply. The write drops that uid from the one apply queue, and every queued output of a tick that used it, repeating until nothing more drops, so a later tick that read an earlier tick's output is dropped too. The next tick continues from the written value. Item uid changes re-register the animator. A writer paused by a removal stays paused until every removed output that already had a value has been written again. A configured input with no value is ignored, including an empty item created by a binding, so it does not keep the writer paused. A derived destination, total, or toggler path that is still queued is required, because the next tick would create it. A write of one removed output does not resume the others. A write of a surviving output does not resume it. A configuration change keeps that pause for outputs the new configuration still writes, and still drops the tick made with the old configuration.
- Calculator inputs are remembered by uid. A write to one of them reruns the calculation, even when the timers are off. Removing a watched path reruns the calculation after the item is gone, and does not write that path back. The uid list does not create a missing item. Adding the same service again updates its index instead of summing it twice. The AC page publishes the service again when its model index changes. Each calculation's reads and writes are recorded with the batch, so cancelling a queued input also drops the aggregate and a gauge maximum that has not been applied. Comparing the calculator's own output, to see whether it changed, is not recorded. A replacement does not inherit the previous calculation's sources from that comparison. An equal result is not written again. If it is still waiting to be applied, the new calculation takes ownership of it, so a removed input cannot cancel it. That includes removing a service that contributed nothing, an unchanged gauge maximum while auto-max stays on, and a gauge write after auto-max is turned off. A result that has already been applied is not claimed. A gauge maximum is recorded only when it is higher than the value this calculation reached on its own. Writing that higher floor cancels the calculation. A gauge maximum that was already applied is not lowered. Removing one calculator output pauses only that output. Later calculations skip it and still update the others. Removing an ancestor of the target pauses the whole calculation. A clearing write is not left owned by the tick it replaces, so a later write of an old input does not cancel the clear. Turning gauge auto-max off drops a gauge maximum that is still waiting, and does not drop the rest of that calculation. Changing the gauge prefix does the same for the old prefix, before the new prefix is stored, including when the system is paused. Deactivating or destroying the calculator also drops a waiting gauge maximum. Retargeting a phase sum clears the old target while a removed leaf is still paused, so that clear does not recreate the deleted leaf.
- `MockValueApplier` owns the only apply queue. A tick is staged there immediately. The drain is held until calculators for that turn have run, then one queued value is applied. Later values wait about 10ms each. A longer queue is not applied in one turn. `notifyUpdate` and `notifyTotal` are records in that same queue. The applier copies the callback and calls it only after `VeQItemMockProducer::setValue()` has applied every uid listed for that record. Replacing a value with a different value drops a notify that depended on the old value, including when that value was already applied and the notify is still waiting on another output, before the replacement's own notify is added. The same value does not drop the notify. A handler can re-register its animator. The applier finishes the current notify pass before starting another. The worker must not emit those QML signals itself: the handler would then run before `setValue()`. `MockManager.removeValue()` and `removeServices()` pause writers under the removed path and drop their tick, including outputs outside that path. They do not write invalidation values. The registration stays. The writer starts again only after every removed output that already had a value has been written. A derived destination, total, or toggler path that was still queued is also required. A configured input with no value and no queued write is not required, including an empty item created by a binding. A write of one removed output does not start it, and a write of a surviving output does not start it, because that would recreate the deleted service. Dropping the registration would leave the QML object thinking it was still registered. `VeQItemMockProducer::setValue()` calls `itemGetOrCreate()` and would recreate the deleted service. Unregistering an animator cancels that animator's queued tick, and ticks that used its outputs. When a newer tick lists a uid as an output, that uid is taken off older tick records. That includes an equal result the newer tick claimed without writing again. A queued tick that read that uid keeps the older inputs and animator, so cancelling them still drops the replacement. A writer that did not read the uid does not take on that dependency. One pass transfers that dependency. A chain of three replacements in the same call can miss the earliest input. No current mock writer replaces two earlier stages while reading only the later one. A record with nothing left waiting is dropped, so the list stays within the number of values still waiting.
- A randomizer or range animator can also write values calculated from its own values on each tick: their sum (`totalTargetUid`), each value divided by another value (`derivedTargetUids` and `derivedDivisorUids`, e.g. current = power / voltage), each value multiplied by another value (`derivedMultiplyTargetUids` and `derivedMultiplierUids`), and the sum of those products (`derivedMultiplyTotalTargetUid`). These are calculated in C++; `*Impl.qml` only supplies the uids. Some other values are still calculated in QML, for example the DC PV total in `SolarInputsImpl.qml` and the DC load total in `SystemDcImpl.qml`.

`MockManager.timersActive` and each animator's `active` flag both have to be true before a timer starts. The interval must be finite, positive, and no greater than `INT_MAX` milliseconds; otherwise the timer is not started. Turning either flag back on continues from the producer, which a GUI write has already updated.

## GUI plugins

`GuiPluginLoader` supports third-party UI extensions:
- Plugins are JSON-defined with QML components
- A plugin's name is `<AppId>.<PluginName>`. The compiler and the loader reject any other name (`GuiPluginLoader::checkPluginName()`). The app IDs `guiv2examples` and `guiv2tests` belong to gui-v2's example and test plugins. The loader accepts them only in a Debug build, or after a call to `GuiPluginLoader::setAcceptExampleAndTestAppIds(true)`, which gui-v2 makes when it runs a UI test (`--ui-test`), and which a unit test program makes before it loads them.
- Integration types: plugin settings pages (type 1), device sub-pages (type 2), navigation pages (type 3), quick access panes (type 4, not in the plugin API yet), a card in the Controls or Switches pane (type 5), and custom branding (type 6)
- A navigation page is inserted at a named gap (`BeforeBoat` through `AfterSettings`). A missing location defaults to `BeforeNotifications`. In the plugin JSON, a present location must be the integer 1-7 for one of those gaps (the `NavigationPageLocation` values); a name or any other value is rejected. The compiler accepts only the name, and only as the last `--navigation` argument, and writes the integer. The gap is not a visible button. Boat and Levels are not always shown. `BeforeBoat` stays first when Boat is hidden. When the RV illustration is selected (`/Settings/Gui/CustomIllustration` is 1), the RV page takes the Boat page's place, and the Boat page is not shown. `BeforeLevels` sits after Overview when Levels is hidden.
- The compiler and the loader reject a navigation page named `BoatPage.qml`, `BriefPage.qml`, `CamperPage.qml`, `OverviewPage.qml`, `LevelsPage.qml`, `NotificationsPage.qml` or `SettingsPage.qml`. gui-v2 remembers a plugin navigation page by its full URL, so two plugins may use the same file name. A caller that passes only the file name selects the first page with that name. Two navigation pages in one plugin must use different file names, because they would have the same URL.
- Where plugins are loaded from depends on the build. On a GX device, the loader loads only the plugins of the apps and the partner pack that venus-extension-manager has enabled: for each `/GxApps/<AppId>` and `/GxPartnerPack/<AppId>` of `com.victronenergy.extensionmanager` whose `Enable` is 1, the plugins listed in its `GuiV2Plugins`, from `/run/venus-extension-manager/GxApps/<AppId>/gui-v2/<plugin name>.json` or `/data/conf/GxPartnerPack/<AppId>/gui-v2/<plugin name>.json`. A WebAssembly build loads them from MQTT, as dbus-flashmq publishes them. A desktop build loads them from the `plugins` directory next to the executable, or from MQTT with `--mqtt`.
- Once the UI is loaded, a change to the plugin JSON reloads the plugins. `GuiPluginLoader.busy` becomes true, so `Global.appDataReady` becomes false. Unless a WebAssembly firmware update has set `Global.needPageReload`, `Main` unloads the UI and `Global.reset()` shows the splash, and the page that was open is not restored. On a GX device, a change to the `Enable` or `GuiV2Plugins` of an app or the partner pack starts that reload. A file system watcher on the plugin directories starts it on a desktop build that is not using MQTT. A WebAssembly build, and a desktop build that loads plugins from MQTT, start it from MQTT.

Plugins are built with `tools/gui-v2-plugin-compiler.py`. `--branding` is passed to `tools/gui-v2-branding-plugin-compiler.py`, which checks and packs that plugin. A Branding file must import `Victron.Branding`; `QtQml` and `QtQuick` are allowed, and the file must not contain a few obvious calls such as `createQmlObject` or `XMLHttpRequest`. The check does not look at property values. Branding plugins have no translations, so a Branding file must not contain `qsTr`, `qsTrId` or `qsTranslate`. The branding compiler packs every `.svg`, `.png`, `.gif`, `.ttf` and `.otf` file under the Branding file's directory, and writes `requiredBrandingVersion` from properties assigned as `name:` on their own line, after indentation. The property names and versions come from `tools/branding-properties.json`, generated from `src/branding/branding.h` by `tools/brandingproperties.py`; the `tst_brandingproperties` test fails if it is out of date. The list is also the checked-in record of the `Victron.Branding` API, and the script will not remove a property from it, or change one, without a new major version. After a release tag contains the list, it also rejects a property the latest release does not have unless the module version is newer than that release. The branding compiler writes the plugin's resource data itself, in `reimpl_qt_rcc`, so it needs no Qt tools; it runs `qmllint` only if it finds both `qmllint` and the `Victron.Branding` module. `tst_plugincompiler` checks that `reimpl_qt_rcc` writes the same resource tree as Qt's `rcc`. The JSON of a Branding plugin lists no translations, and the loader installs no translator for a plugin whose `translations` array is empty. See [Custom branding plugins](branding-plugins.md).

A plugin with a Branding integration must not have any other integration. The compiler rejects that mix, and the loader does not enable a plugin whose JSON contains it. The loader logs `Ignoring plugin <name> at index <i> - a Branding integration cannot be combined with another integration`. A plugin without a Branding integration may still combine the other integration types.

`tools/gui-v2-brand-plugin-builder.py` builds a custom branding plugin from command-line options, such as the brand color and the start-up logos, so that a `Branding.qml` does not have to be written by hand. The script makes the `Branding.qml` and packs it, with the given images, in memory: the branding compiler's `reimpl_qt_rcc_from_memory` returns the resource data, and the plugin compiler's `compiled_json_text` returns the plugin's JSON. It writes only the compiled plugin, to `<AppId>.<PluginName>.json` or to the file that `--output` gives. `tst_brandpluginbuilder` tests it. See [Custom branding plugins](branding-plugins.md#the-brand-plugin-builder).

### Installer information

The installer's details are not a plugin integration. venus-extension-manager publishes them under `/InstallerInformation` of `com.victronenergy.extensionmanager`, and `Services.installerInformation` (`data/InstallerInformation.qml`) reads them. The logo is published as a `data:` URL, which holds the whole image, so gui-v2 shows it in the same way on a GX device and in WebAssembly. While the company name and the logo are set, the status bar shows `InstallerButton`, which shows the logo. In landscape, it is shown on every main page, and it is the left-most button. In portrait, it is shown only on the Brief page, in place of the page's title. It is not shown while a page is open on top of the main pages. The button opens `InstallerDialog`, which shows the logo, the company name and the other details.

### Apps

venus-extension-manager installs apps from `.gx-app` files, and at most one partner pack from a `.gx-partner-pack` file. `com.victronenergy.extensionmanager` publishes each app under `/GxApps/<AppId>`, and the partner pack under `/GxPartnerPack/<AppId>`. `BaseExtensionManager` (C++) reads the apps and the file exchange session, and writes the requests that start, confirm, cancel and dismiss a session. `ExtensionManager` (`data/common/ExtensionManager.qml`) extends it with the texts that it shows, and shows in toasts the results of the requests, sessions and app removals that this GUI started. The pages use `Services.extensionManager`, which is not unloaded with the UI, so that gui-v2 still follows its own session after the UI is reloaded.

While `com.victronenergy.extensionmanager` publishes `/Mode`, Settings -> Integrations has an Apps section, whose Manage apps entry opens `PageSettingsApps`. That page lists the apps, but not the partner pack, and adds an app or a partner pack. Each app's row shows "Failed" for a corrupt app, "Not compatible" for an app that needs a newer Venus OS version, and otherwise "Enabled" or "Disabled". An app's page, `PageSettingsApp`, turns the app on or off, updates it, removes it, shows its details, and opens the settings pages of the app's plugins. A corrupt app can only be removed, so its page shows only the Remove button.

Adding, updating and removing an app, and turning it on or off, need the Installer access level. Apps cannot be added or updated via VRM.

Adding an app or a partner pack, or updating an app, is a file exchange session. There is at most one session. Every GUI sees it, but only the GUI that started it follows it and keeps it alive, so that venus-extension-manager cancels the session if that GUI stops, such as when its browser tab is closed. `AppSessionDialog` shows the session: on a GX device, a QR code of the address that a phone sends the file to, and in a browser, the upload of the file. `PageSettingsAppReview` shows the details of the file, and confirms the session. A toast says what was added, updated or removed.

### Victron.Branding module

The `Branding` type is in its own QML module, `Victron.Branding` (`src/branding/`, `cmake/ModuleBranding.cmake`), so that a custom branding plugin is checked against this one small module, and so that it has its own version. The module's `qmldir` and `qmltypes` are installed next to the plugin compiler, which runs `qmllint` against them.

Plugin settings pages, device sub-pages and navigation pages are written with the `Victron.GuiPlugins` types. Settings and device pages are opened with `Global.pageManager.pushPluginPage()`, which shows the plugin page inside a `PluginHostPage`, defined in `PageStack.qml`, that owns it. A navigation page is loaded into the swipe view at its location. It is not opened with `pushPluginPage()`. A card in the Controls or Switches pane is a `PluginCard`, which `ControlCardsPage` or `AuxCardsPage` shows after its own cards, in the same list: a `CombinedListModel` (`src/combinedlistmodel.h`) gives the list the rows of the pane's own model, followed by the rows of a `GuiPluginIntegrationModel`. When the plugins are loaded, `GuiPluginLoader` compiles each card's file, and leaves out a card whose file has an error, so that a pane does not count a card that it cannot show. See [GUI plugins](gui-plugins.md).

### Module dependencies

`Victron.GuiPlugins` (`guiplugins/`, `cmake/ModuleGuiPlugins.cmake`) is the module that plugin pages import. Its types wrap the `Victron.VenusOS` types, so `Victron.VenusOS` must never use `Victron.GuiPlugins`: no QML import, no entry in `IMPORTS` or `DEPENDENCIES`, no include of its headers, and no link to its library. Only the app and the tests may link it.

`Victron.VeUtil` holds `VeQuickItem`, the `VeQItem` producers (MQTT, and D-Bus outside WebAssembly) and the other QML types of the `src/veutil` submodule. The submodule builds it (`src/veutil/CMakeLists.txt`, added with `add_subdirectory()` in `cmake/VeUtil.cmake`), with options that gui-v2 sets from its own build: `VEUTIL_DBUS` and `VEUTIL_MQTT_WEBSOCKETS`. It depends only on Qt and must not use another Victron module. It is built in its own directory, and the gui-v2 source directories are not on its include path. `Victron.VenusOS` imports it (`IMPORTS` in `qt_add_qml_module()`) and links it, so a QML file that imports `Victron.VenusOS` sees `VeQuickItem` without importing `Victron.VeUtil` itself. A small app that only needs device data, such as a standalone illustration built for WebAssembly, can add the veutil directory with `add_subdirectory()` and link `VictronVeUtil` without gui-v2.

`Victron.Camper` (`components/camper/`, `cmake/ModuleCamper.cmake`) is the RV illustration. It uses only Qt Quick (and `QtQuick.Controls.impl`, for `ColorImage`) and must not use another Victron module, not even `Victron.VeUtil`: it reads no device values itself, so that the standalone app in `tools/camperview` can build it without gui-v2. Its hosts read the values and pass them in. `pages/CamperPage.qml` passes gui-v2's values, colors, fonts and number formatting. The standalone app links `Victron.VeUtil` itself and reads the values with `VeQuickItem` over MQTT. The tests link `Victron.Camper` too.

`tools/moduledependencies.py` checks these rules for the modules built from `cmake/`, and the `tst_moduledependencies` test fails if one is broken. CMake also reads the targets' real link libraries at configure time (`cmake/CheckModuleLinks.cmake`) and stops if `VictronVenusOS` links `VictronGuiPlugins`, or if `VictronBranding`, `VictronVeUtil` or `VictronCamper` links another Victron library. `tools/moduledependencies.py` finds each module's files in the source lists in `cmake/`: the `set()` and `list(APPEND)` variables whose names start with the module's target name, such as `VictronVenusOS_CPP_SOURCES`. So keep each module's files in variables named that way (`VictronGuiPlugins_...` for `Victron.GuiPlugins`), and do not give a `Victron.GuiPlugins` header the same file name as a `Victron.VenusOS` header.

Any other QML module provided in the future, for a specific kind of plugin, must also not import `Victron.VenusOS` or `Victron.GuiPlugins`, to avoid a circular import or leaking implementation details into that plugin's API.

`Victron.GuiPlugins` may use `Victron.VenusOS` in its own code, but no `Victron.VenusOS` type may appear in its API, because plugins do not import `Victron.VenusOS`. `tools/guipluginsapi.py` checks this, and keeps the checked-in record of the API, `tools/guiplugins-api.json`; the `tst_guipluginsapi` test fails if either is wrong. The plugin compiler reads the record to write each plugin's `requiredGuiPluginsVersion`. See [Changing Victron.GuiPlugins](gui-plugins.md#changing-victronguiplugins-gui-v2-contributors).

## Translations

See [Internationalisation and Localisation](.github/i18n-l10n.md) for full details.

In brief: all user-visible strings use `qsTrId("id")` with `//% "Source text"` comments. `CommonWords.qml` centralizes reused strings. Dynamic language changes at runtime must continue to work — always use `qsTrId()` in binding expressions, never in imperative code.

## Unit tests

See [Unit Tests](.github/unit-tests.md) for full details on creating, running, and writing effective unit tests.

Tests use Qt's `QuickTest` framework with QML `TestCase` types. Each test has a C++ runner (`tst_<name>.cpp`) and QML test file (`tst_<name>.qml`). Tests that need data use the mock backend via `MockManager`.

## Visual regression tests

See [Visual Regression Tests](.github/visual-regression-tests.md) for the image-capture testing system.

The application runs in automated test mode (`--mock --ui-test <config>`), navigates through the UI, captures screenshots, and compares them to a known-good baseline using the `tools/uicompare` comparison tool. This ensures UI changes don't introduce unintended visual regressions.

## Key patterns

### Accessing device data from QML

```qml
// Direct path binding
VeQuickItem {
    uid: BackendConnection.serviceUidForType("system") + "/Dc/Battery/Power"
}

// Via data source singletons
Text { text: Global.system.battery.stateOfCharge }

// Via device model
FilteredDeviceModel {
    serviceTypes: ["solarcharger"]
}
```

### Creating a settings page

```qml
Page {
    title: "My Settings"

    GradientListView {
        model: ListItemComponentModel {
            ListItemComponent {
                ListNavigation { text: "Sub-page"; onClicked: Global.pageManager.pushPage(subPageComponent) }
            }
            ListItemComponent {
                ListSwitch { text: "Enable feature"; dataItem.uid: settingsUid + "/Path/To/Setting" }
            }
            ListItemComponent {
                ListSpinBox { text: "Max value"; dataItem.uid: settingsUid + "/Path/To/Value" }
            }
        }
    }
}
```

Access-level hiding of a ListItemComponent row is `ListItemComponent.showAccessLevel` (the model filters `ListItemComponent.effectiveVisible`). Set it on the `ListItemComponent`, not only on the list item. Non-ListItemComponent `ListSetting` rows (`listItemComponent` unset) still use their own `showAccessLevel`; see [Device Settings](.github/device-settings.md).

### Conditional UI based on backend data

```qml
Loader {
    active: Global.system.hasGridMeter  // only show when grid meter is detected
    sourceComponent: GridWidget { }
}
```

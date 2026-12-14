guiv2examples.DeviceListExample: a plugin that adds pages to a device's page

gui-v2 loads this example only in a Debug build, or when it runs a UI
test, because its app ID, guiv2examples, is only for examples. See
../README.md.

Each page's base type is a PluginDevicePage, from Victron.GuiPlugins. The app sets
its serviceUid, productId and deviceName properties when it opens the page.
The rules that plugin pages must follow are in .github/gui-plugins.md in the
gui-v2 source. DeviceListExample_ComponentError.qml does not compile, on
purpose, to show that a broken plugin page does not break the GUI.

1) Compile this plugin for gui-v2 using the gui-v2-plugin-compiler

Run the following in a terminal which has sourced the Venus OS SDK environment:

python3 ../../tools/gui-v2-plugin-compiler.py \
    --appid guiv2examples \
    --pluginname DeviceListExample \
    --plugintitle "Device List Example" \
    --min-required-version v1.4.1 \
    --devicelist 0x106 DeviceListExample_CellVoltages.qml devicelistexample_cellvoltages_title_cell_voltages \
    --devicelist 0x106 DeviceListExample_CellTemperatures.qml 'Cell Temperatures' \
    --devicelist 0x106 DeviceListExample_ComponentError.qml 'Invalid Customisation'

To run it on a GX device, compile it with your own app ID in place of guiv2examples, and use that app ID in the names below too: gui-v2 loads the guiv2examples app ID only in a Debug build.

2) To try it on a GX device, pack it into an app and add it, as
described in venus-extension-manager's Building a GX app file:
https://github.com/victronenergy/venus-extension-manager/blob/master/tools/README.md
Build it with gx-app-build, copy it to the GX device and run `vam add <your app ID>.gx-app`. An app is
added turned off. Turn it on in the GUI, as described in App management,
https://github.com/victronenergy/venus-extension-manager/blob/master/docs/app-management.md,
or run `vam enable <your app ID>`.
To remove it, see App
management, https://github.com/victronenergy/venus-extension-manager/blob/master/docs/app-management.md, or run
`vam remove <your app ID>`. On a desktop
build of gui-v2, copy guiv2examples.DeviceListExample.json into the plugins directory next to
the venus-gui-v2 executable instead.

3) Run gui-v2 in mock mode, e.g. `/opt/victronenergy/venus-gui-v2 --mock --no-mock-timers`
4) Navigate to Settings -> Integrations -> UI Plugins and confirm the guiv2examples.DeviceListExample plugin exists
5) Navigate to Settings -> Device List -> Skylla-i 24/100 and find the plugin-provided entries there

Note that the custom entries provided by the guiv2examples.DeviceListExample plugin will only be displayed in the Device List page for "Skylla-i 24/100" devices which have product id "0x106".

guiv2examples.SimpleExample: a plugin that adds a settings page

gui-v2 loads this example only in a Debug build, or when it runs a UI
test, because its app ID, guiv2examples, is only for examples. See
../README.md.

The page has one switch. It is written with the Victron.GuiPlugins types
(PluginPage, PluginItemListView and PluginListSwitch); a plugin page
must not import Victron.VenusOS. The rules that plugin pages must follow are
in .github/gui-plugins.md in the gui-v2 source.

1) Compile this plugin for gui-v2 using the gui-v2-plugin-compiler

Run the following in a terminal which has sourced the Venus OS SDK environment:

python3 ../../tools/gui-v2-plugin-compiler.py \
    --appid guiv2examples \
    --pluginname SimpleExample \
    --plugintitle "Simple Example" \
    --min-required-version v1.4.1 \
    --settings SimpleExample_PageSettingsSimple.qml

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
build of gui-v2, copy guiv2examples.SimpleExample.json into the plugins directory next to
the venus-gui-v2 executable instead.

3) Run gui-v2 in mock mode, e.g. `/opt/victronenergy/venus-gui-v2 --mock --no-mock-timers`
4) Navigate to Settings -> Integrations -> Manage apps, and select the plugin's app. In mock mode, the guiv2examples app is named "gui-v2 examples". Select App settings to see the settings page. If more than one example with a settings page is installed, each App settings row shows its plugin's title: select the one showing "Simple Example".

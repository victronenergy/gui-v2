guiv2examples.FullApiExample: a plugin that uses every type in Victron.GuiPlugins

gui-v2 loads this example only in a Debug build, or when it runs a UI
test, because its app ID, guiv2examples, is only for examples. See
../README.md.

It adds a settings page with seven subpages, and a page on the page of a
Skylla-i charger (product id 0x106), with a subpage of its own:

- FullApiExample_Main.qml: the settings page, with navigation list items.
- FullApiExample_Readings.qml: text, quantities in each unit, and
  temperatures.
- FullApiExample_Devices.qml: the devices of one service type, such as
  every tank, and a value read from each device's service uid.
- FullApiExample_Settings.qml: switches, text fields, numbers, options and
  buttons, with and without data items, and a dialog that asks the user to
  confirm a change.
- FullApiExample_CustomItems.qml: list items with content of their own,
  drawn with PluginPalette colors, and a label and a button of your own.
- FullApiExample_AccessLevels.qml: list items shown, or changed, only from an
  access level.
- FullApiExample_WordsAndIcons.qml: the common words, already translated,
  and the icons, drawn in the GUI's colors.
- FullApiExample_Card.qml: cards with an icon, a title and a status, and
  content of your own, in a list of cards laid out as in the Controls
  pane. The pump card has a number in the GUI's font for numbers, and a
  switch, a button and a slider, as flat list items.
- FullApiExample_Device.qml: the device page.
- FullApiExample_Paths.qml: the paths of the device, with their values,
  opened from the device page. A path with child paths opens the page
  again, for those paths.

Together, the pages show every type in the API. A member that several types
share, such as preferredVisible, showAccessLevel, writeAccessLevel, click()
and checkWriteAccessLevel(), works the same way on each type, so it is shown
on one of them. Apart from the
common words in PluginWords, the text is not translated, to keep the pages
short: guiv2examples.SimpleTrExample shows how to translate a plugin. The rules that
plugin pages must follow, and a reference for each type, are in
.github/gui-plugins.md in the gui-v2 source.

1) Compile this plugin for gui-v2 using the gui-v2-plugin-compiler

Either: run the following in a terminal which has sourced the Venus OS SDK environment:

python3 ../../tools/gui-v2-plugin-compiler.py \
    --appid guiv2examples \
    --pluginname FullApiExample \
    --min-required-version v1.4.1 \
    --settings FullApiExample_Main.qml \
    --devicelist 0x106 FullApiExample_Device.qml 'Full API example'

Alternatively: copy the contents of this directory to the device, ssh in, and compile it on device (first install the compiler on the device, see .github/gui-plugins.md):

rsync -avc . root@gx.device.ip.address:/tmp/guiv2examples.FullApiExample/
ssh root@gx.device.ip.address
cd /tmp/guiv2examples.FullApiExample/
python3 /opt/victronenergy/gui-v2/gui-v2-plugin-compiler.py \
    --appid guiv2examples \
    --pluginname FullApiExample \
    --min-required-version v1.4.1 \
    --settings FullApiExample_Main.qml \
    --devicelist 0x106 FullApiExample_Device.qml 'Full API example'

To run it on a GX device, compile it with your own app ID in place of guiv2examples, and use that app ID in the names below too: gui-v2 loads the guiv2examples app ID only in a Debug build.

For a testing install on a GX device, add `--install <gx-host> --ssh-key <private-key>` to the command above. It connects as root and does steps 2 and 3. Or do them by hand:

2) Copy the output file `guiv2examples.FullApiExample.json` to /data/apps/available/guiv2examples.FullApiExample/gui-v2/guiv2examples.FullApiExample.json on device: `mkdir -p /data/apps/available/guiv2examples.FullApiExample/gui-v2/ && cp guiv2examples.FullApiExample.json /data/apps/available/guiv2examples.FullApiExample/gui-v2/guiv2examples.FullApiExample.json`
3) Symlink the `guiv2examples.FullApiExample` directory as follows: `ln -s /data/apps/available/guiv2examples.FullApiExample /data/apps/enabled/guiv2examples.FullApiExample` on device
4) Run gui-v2 to test it. Mock mode is not required, but it is useful during testing: the mock backend includes a Skylla-i, and Reset to defaults can create the example's settings. For example: `/opt/victronenergy/venus-gui-v2 --mock --no-mock-timers`
5) Navigate to Settings -> Integrations -> Apps -> gui-v2 examples. The mock backend lists the example plugins as that app. Select the App settings row marked FullApiExample to see the settings page.
6) In mock mode, open the Settings subpage and click Reset to defaults to create the example's settings. On a GX device, create them with the dbus command below.
7) Open a Skylla-i (product id 0x106) from Settings -> Device List, then Full API example, to see the device page. In mock mode that device is Skylla-i 24/100.

The example's settings
----------------------

The Settings and Custom items subpages change the plugin's own settings,
under /Settings/FullApiExample/ in com.victronenergy.settings. A plugin's
settings must exist before the GUI can change them. On a GX device, the
plugin's own service normally creates them when it starts.

In mock mode, the settings do not exist until Reset to defaults, on the
Settings subpage, writes them.

When gui-v2 is not in mock mode, create the settings on the GX device with:

dbus -y com.victronenergy.settings /Settings AddSettings '%[
    {"path": "FullApiExample/Enabled", "default": 1, "min": 0, "max": 1},
    {"path": "FullApiExample/ReportDays", "default": 1, "min": 1, "max": 7},
    {"path": "FullApiExample/Name", "default": ""},
    {"path": "FullApiExample/CurrentLimit", "default": 16.0, "min": 0.0, "max": 32.0},
    {"path": "FullApiExample/Mode", "default": 1, "min": 0, "max": 2},
    {"path": "FullApiExample/Level", "default": 3, "min": 1, "max": 5}]'

An existing setting keeps its value. Remove the settings again with:

dbus -y com.victronenergy.settings /Settings RemoveSettings '%["FullApiExample/Enabled", "FullApiExample/ReportDays", "FullApiExample/Name", "FullApiExample/CurrentLimit", "FullApiExample/Mode", "FullApiExample/Level"]'

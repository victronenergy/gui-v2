guiv2examples.QuickAccessExample - Type 4 (QuickAccessPane) Plugin
==================================================================

gui-v2 loads this example only in a Debug build, or when it runs a UI
test, because its app ID, guiv2examples, is only for examples. See
../README.md.

Adds a brick icon to the status bar. Pressing it opens a full-screen
overlay pane (like the built-in Controls and Switches panes) with three
cards, laid out as in the Controls pane: a battery card with the state
of charge, voltage and power, a solar card with DC PV power, and a pump
card with a local toggle. The pane imports only Victron.GuiPlugins. To
show devices, such as tanks, use a PluginDeviceModel, as FullApiExample
does.


1) Build the plugin

  cd examples/guiv2examples.QuickAccessExample/
  python3 ../../tools/gui-v2-plugin-compiler.py \
    --appid guiv2examples \
    --pluginname QuickAccessExample \
    --plugintitle "Quick Access Example" \
    --quickaccess QuickAccessExample_Pane.qml icon_brick_off.svg icon_brick_on.svg

This produces guiv2examples.QuickAccessExample.json. The compiler also packs the
other images in the directory, such as icon_solar.svg, the solar
card's icon.

2) Deploy to device

To run it on a GX device, compile it with your own app ID in place of
guiv2examples, and use that app ID in the names below too: gui-v2 loads
the guiv2examples app ID only in a Debug build.

To try it on a GX device, pack it into an app and add it, as
described in venus-extension-manager's Building a GX app file:
https://github.com/victronenergy/venus-extension-manager/blob/master/tools/README.md
Build it with gx-app-build, copy it to the GX device and run `vam add <your app ID>.gx-app`. An app is
added turned off. Turn it on in the GUI, as described in App management,
https://github.com/victronenergy/venus-extension-manager/blob/master/docs/app-management.md,
or run `vam enable <your app ID>`.
To remove it, see App
management, https://github.com/victronenergy/venus-extension-manager/blob/master/docs/app-management.md, or run
`vam remove <your app ID>`. On a desktop
build of gui-v2, copy guiv2examples.QuickAccessExample.json into the plugins directory next to
the venus-gui-v2 executable instead.

3) Verify

The status bar gains a brick icon (outlined). Tapping it slides in the
pane. The cards stand side by side, and scroll sideways; in portrait
layout, they stand one above the other, and scroll up and down. The
battery card shows the state of charge, voltage and power, and whether
the battery is charging. The solar card shows DC PV power. The pump
card has a local toggle: it does not control a pump. With key
navigation, the Left and Right keys move between the cards (in portrait
layout, the Up and Down keys do, past the first or last item in a
card), and the Up and Down keys move between the items in a card.
The icon switches to the filled variant (icon_brick_on.svg) while the
pane is open. Tap the icon again (or press Escape) to dismiss.

This pane needs a gui-v2 that can open a quick access pane. Do not set
--min-required-version to an older gui-v2 release: those builds do not
have this pane.

guiv2examples.CardExample - Type 5 (QuickAccessPaneCard) Plugin
===============================================================

gui-v2 loads this example only in a Debug build, or when it runs a UI
test, because its app ID, guiv2examples, is only for examples. See
../README.md.

Injects a compact dashboard card into the Controls pane (the overlay
opened by the controls icon in the status bar). The card shows battery,
solar, and water status in a compact row layout, plus a water pump
switch.

Card types:
  cardType 1 = Controls pane (appears alongside ESS, EVCS, inverter cards)
  cardType 2 = Switches pane (appears alongside switch group cards)

This example uses cardType 1 (Controls).


1) Build the plugin

  cd examples/guiv2examples.CardExample/
  python3 ../../tools/gui-v2-plugin-compiler.py \
    --appid guiv2examples \
    --pluginname CardExample \
    --plugintitle "Card Example" \
    --card CardExample_BatteryCard.qml 1

This produces guiv2examples.CardExample.json.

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
build of gui-v2, copy guiv2examples.CardExample.json into the plugins directory next to
the venus-gui-v2 executable instead.

3) Verify

Tap the controls icon (top-left of the status bar) to open the Controls
pane. The Plugin dashboard card appears after the built-in control cards,
showing battery, solar, water, and the water pump switch.

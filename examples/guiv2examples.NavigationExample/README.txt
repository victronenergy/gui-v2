guiv2examples.NavigationExample - a navigation page

gui-v2 loads this example only in a Debug build, or when it runs a UI
test, because its app ID, guiv2examples, is only for examples. See
../README.md.

Adds a page to the main navigation bar, with a brick icon. The page is
a PluginPage. It imports only Victron.GuiPlugins. The rules are in
.github/gui-plugins.md.

The page draws four tiles of its own: battery state of charge (with a
bar, and whether the battery is charging), battery power, DC PV power,
and DC system power. The tiles take their colors and text sizes from
PluginPalette, so they follow light and dark mode and custom branding.
The tile background is a dark brand color, made with Qt.tint() and
Qt.alpha(). The tiles are in two rows and two columns in landscape
layout, and in one column in portrait layout
(PluginPalette.orientation). The page only shows values. To list
devices, such as tanks, use a PluginDeviceModel, as guiv2examples.FullApiExample
does.

The bar title is the compiler argument below, navigationexample_title.
It is the translation id of the page title, so it is translated, and
shows "Example" in English. It is shown in the navigation bar, and in
the status bar in portrait layout.


1) Compile

  cd examples/guiv2examples.NavigationExample/
  python3 ../../tools/gui-v2-plugin-compiler.py \
    --appid guiv2examples \
    --pluginname NavigationExample \
    --plugintitle "Navigation Example" \
    --min-required-version v1.4.1 \
    --navigation NavigationExample_Page.qml \
      icon_brick.svg navigationexample_title BeforeNotifications

This writes guiv2examples.NavigationExample.json. BeforeNotifications means the page
is inserted in the navigation bar in the gap immediately before
Notifications. Omitting the location does the same: that is the default.
The other rules are in .github/gui-plugins.md.

Other examples use v1.4.1 because that is the Victron.GuiPlugins
minimum they need. This page also needs a gui-v2 that loads navigation
pages. The loader rejects a plugin whose minimum is newer than the
running gui-v2.

2) Deploy to a GX device

To run it on a GX device, compile it with your own app ID in place of
guiv2examples, and use that app ID in the names below too: gui-v2 loads
the guiv2examples app ID only in a Debug build.

  scp guiv2examples.NavigationExample.json root@venus.local:/tmp/
  ssh root@venus.local
  mkdir -p /data/apps/available/guiv2examples.NavigationExample/gui-v2/
  cp /tmp/guiv2examples.NavigationExample.json /data/apps/available/guiv2examples.NavigationExample/gui-v2/
  ln -sf /data/apps/available/guiv2examples.NavigationExample /data/apps/enabled/guiv2examples.NavigationExample
  svc -t /service/start-gui

Or add --install <gx-host> --ssh-key <private-key> to the compile
command. That is for testing only.

3) Verify

The navigation bar now shows:

  Boat | Brief | Overview | Levels | Example | Notifications | Settings

Tap the brick icon. The page shows the four tiles, in a grid of two by
two in landscape layout, or in one column in portrait layout.

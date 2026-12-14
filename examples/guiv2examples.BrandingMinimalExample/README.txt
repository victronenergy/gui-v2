guiv2examples.BrandingMinimalExample: the smallest custom branding plugin

gui-v2 loads this example only in a Debug build, or when it runs a UI
test, because its app ID, guiv2examples, is only for examples. See
../README.md.

This plugin sets one custom branding color, color_brand, and nothing else. Buttons,
the active navigation-bar button, and selection become mid orange, in both
Dark and Light. Informative notifications stay Victron blue. Everything else
stays as Victron's: the backgrounds, text colors, fonts, status colors, and
logos.

The rules that a Branding file must follow, and the list of Branding
properties, are in .github/branding-plugins.md in the gui-v2 source.
examples/guiv2examples.BrandingExample shows a fuller custom branding plugin, with backgrounds and
logos.

1) Compile this plugin for gui-v2 using the gui-v2-plugin-compiler

Run the following in a terminal which has sourced the Venus OS SDK environment:

python3 ../../tools/gui-v2-plugin-compiler.py --appid guiv2examples --pluginname BrandingMinimalExample --plugintitle "Branding Minimal Example" --branding Branding.qml

To run it on a GX device, compile it with your own app ID in place of guiv2examples, and use that app ID in the names below too: gui-v2 loads the guiv2examples app ID only in a Debug build.

The compiler first checks Branding.qml: the imports, and a few names that
must not appear (see .github/branding-plugins.md). It does not check the
color. Fix each problem that it reports at file:line:column, and compile
again.

2) Install the plugin. To try it on a GX device, pack it into a partner
pack and add it, as described in venus-extension-manager's Partner packs:
https://github.com/victronenergy/venus-extension-manager/blob/master/tools/README.md#partner-packs
Build it with gx-app-build, copy it to the GX device and run `vam add <your app ID>.gx-partner-pack`.
venus-extension-manager turns branding on as it is added.

3) The colors change straight away.
4) Switch Settings -> General -> Display & Appearance -> GX display appearance
between Dark and Light: the brand color is orange in both.
5) To go back to Victron's colors, remove its app, as described in App
management, https://github.com/victronenergy/venus-extension-manager/blob/master/docs/app-management.md,
or run `vam remove <your app ID>` on the device.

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

Either: run the following in a terminal which has sourced the Venus OS SDK environment:

python3 ../../tools/gui-v2-plugin-compiler.py --appid guiv2examples --pluginname BrandingMinimalExample --plugintitle "Branding Minimal Example" --branding Branding.qml

Alternatively: copy the contents of this directory to the device, ssh in, and compile it on device (first install the compiler on the device, see .github/gui-plugins.md):

rsync -avc . root@gx.device.ip.address:/tmp/guiv2examples.BrandingMinimalExample/
ssh root@gx.device.ip.address
cd /tmp/guiv2examples.BrandingMinimalExample/
python3 /opt/victronenergy/gui-v2/gui-v2-plugin-compiler.py --appid guiv2examples --pluginname BrandingMinimalExample --plugintitle "Branding Minimal Example" --branding Branding.qml

To run it on a GX device, compile it with your own app ID in place of guiv2examples, and use that app ID in the names below too: gui-v2 loads the guiv2examples app ID only in a Debug build.

The compiler first checks Branding.qml: the imports, and a few names that
must not appear (see .github/branding-plugins.md). It does not check the
color. Fix each problem that it reports at file:line:column, and compile
again.

2) Install the plugin. Either add
`--install gx.device.ip.address --ssh-key <private-key>` to the compile command
in step 1, which connects as root, copies the plugin to the device and enables
it, or do that by hand:
- Copy the output file `guiv2examples.BrandingMinimalExample.json` to /data/apps/available/guiv2examples.BrandingMinimalExample/gui-v2/guiv2examples.BrandingMinimalExample.json on device: `mkdir -p /data/apps/available/guiv2examples.BrandingMinimalExample/gui-v2/ && cp guiv2examples.BrandingMinimalExample.json /data/apps/available/guiv2examples.BrandingMinimalExample/gui-v2/guiv2examples.BrandingMinimalExample.json`
- Symlink the `guiv2examples.BrandingMinimalExample` directory as follows: `ln -s /data/apps/available/guiv2examples.BrandingMinimalExample /data/apps/enabled/guiv2examples.BrandingMinimalExample` on device

3) The GUI reloads its plugins when /data/apps/enabled/ changes, so the colors
change straight away.
4) Switch Settings -> General -> Display & Appearance -> GX display appearance
between Dark and Light: the brand color is orange in both.
5) To go back to Victron's colors, remove the link:
`rm /data/apps/enabled/guiv2examples.BrandingMinimalExample`

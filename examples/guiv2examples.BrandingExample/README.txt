guiv2examples.BrandingExample: a custom branding plugin

gui-v2 loads this example only in a Debug build, or when it runs a UI
test, because its app ID, guiv2examples, is only for examples. See
../README.md.

This plugin changes the GUI's colors, splash logos, and the start-up gauge
animation: a mid orange brand and info color, very dark grey Dark backgrounds,
mid grey Light backgrounds, an amber warning color, a slightly darker success
green, its own splash logos, and an orange gauge animation. It has no pages
of its own.

The rules that a Branding file must follow, and the list of Branding
properties, are in .github/branding-plugins.md in the gui-v2 source.
examples/guiv2examples.BrandingMinimalExample shows the smallest custom branding plugin: one color.

Files:
- Branding.qml: the custom branding values
- logo.svg: the splash icon, in the left 54x54 of a 285x54 canvas. The icon
  and the wordmark are stretched to the same box, so they share that canvas.
  It keeps its own colors (splash_logo_icon_preserve_colors), so it has a
  dark outline that shows on the Light background.
- wordmark.svg: the splash text "EXAMPLE", drawn as paths on the same canvas,
  to the right of the icon. The GUI tints it: white in Dark, dark grey in Light.
- splash_gauge.gif: the start-up gauge animation. It is Victron's 5" intro
  (images/gauge_intro_5_matte_black.gif) with the blue shades recolored to
  orange, keeping each shade's lightness. splash_gauge_animation is set, and
  splash_gauge_animation_light is not, so this file plays in both schemes,
  all the way to its last frame.

1) Compile this plugin for gui-v2 using the gui-v2-plugin-compiler

Either: run the following in a terminal which has sourced the Venus OS SDK environment:

python3 ../../tools/gui-v2-plugin-compiler.py --appid guiv2examples --pluginname BrandingExample --plugintitle "Branding Example" --branding Branding.qml

Alternatively: copy the contents of this directory to the device, ssh in, and compile it on device (first install the compiler on the device, see .github/gui-plugins.md):

rsync -avc . root@gx.device.ip.address:/tmp/guiv2examples.BrandingExample/
ssh root@gx.device.ip.address
cd /tmp/guiv2examples.BrandingExample/
python3 /opt/victronenergy/gui-v2/gui-v2-plugin-compiler.py --appid guiv2examples --pluginname BrandingExample --plugintitle "Branding Example" --branding Branding.qml

To run it on a GX device, compile it with your own app ID in place of guiv2examples, and use that app ID in the names below too: gui-v2 loads the guiv2examples app ID only in a Debug build.

The compiler first checks Branding.qml: the imports, and a few names that
must not appear (see .github/branding-plugins.md). It does not check the
values. Fix each problem that it reports at file:line:column, and compile
again. Then it runs qmllint, if qmllint is installed. On the device it is
not; the compiler says that it skipped it. It also packs every .svg, .png,
.gif, .ttf and .otf file in this directory, here logo.svg, wordmark.svg and
splash_gauge.gif.

2) Install the plugin. Either add
`--install gx.device.ip.address --ssh-key <private-key>` to the compile command
in step 1, which connects as root, copies the plugin to the device and enables
it, or do that by hand:
- Copy the output file `guiv2examples.BrandingExample.json` to /data/apps/available/guiv2examples.BrandingExample/gui-v2/guiv2examples.BrandingExample.json on device: `mkdir -p /data/apps/available/guiv2examples.BrandingExample/gui-v2/ && cp guiv2examples.BrandingExample.json /data/apps/available/guiv2examples.BrandingExample/gui-v2/guiv2examples.BrandingExample.json`
- Symlink the `guiv2examples.BrandingExample` directory as follows: `ln -s /data/apps/available/guiv2examples.BrandingExample /data/apps/enabled/guiv2examples.BrandingExample` on device

3) The GUI reloads its plugins when /data/apps/enabled/ changes, so the colors
change straight away. The splash logos and gauge animation show only when the
GUI starts, so restart it to see them: `svc -d /service/start-gui && svc -u /service/start-gui`
4) Switch Settings -> General -> Display & Appearance -> GX display appearance
between Dark and Light, and compare with the expected result below.
5) To go back to Victron's colors, logos, and gauge animation, remove the link:
`rm /data/apps/enabled/guiv2examples.BrandingExample`

Expected result:
- Splash: the orange hexagon and "EXAMPLE", not Victron's logos. The gauge is
  the orange recolor of Victron's 5" intro, played to its last frame, in both
  Dark and Light. Not Victron's blue animation.
- Dark: mid orange buttons, active navigation-bar button and selection, with
  dark labels, on very dark grey (#1A1A1A).
- Light: the same orange, with dark labels, on mid grey (#ADADAD). The Light
  colors are worked out from the Dark ones; light_mode_background_factor 0.45
  makes the Light backgrounds mid grey instead of near white.
- Warnings are amber in both schemes. Informative notifications use the same
  orange as the brand. Success is a slightly darker green (#67B03F). Errors
  stay Victron red.
- The key navigation highlight (when using keys or buttons) is that green
  in Dark and amber in Light.
- Colors that show data (tank, temperature, and similar) do not change.

Known weak spots of this example. They are left in on purpose, to show what to
look for:
- Light: the orange fill is barely lighter or darker than the mid grey
  background. Buttons still show by their label and shape, and by hue.
- Light: the success green, Victron red, and the amber warning (which is also
  the Light key navigation highlight), are weak on the mid grey background. A
  lighter Light background helps: raise light_mode_background_factor towards 1.
- Dark has no weak spots.

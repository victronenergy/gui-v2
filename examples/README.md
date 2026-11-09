# gui-v2 Plugin Examples

Example plugins demonstrating each integration type supported by the
gui-v2 plugin system. See each example's README.txt for build and
deploy instructions.

## Integration Types

| Type | Name                       | Where it appears                                     | Example                              |
| ---- | -------------------------- | ---------------------------------------------------- | ------------------------------------ |
| 1    | **PluginSettingsPage**     | Settings > Integrations > Manage apps > *your app* > App settings | `guiv2examples.SimpleExample/`, `guiv2examples.SimpleTrExample/` |
| 2    | **DeviceListSettingsPage** | Device list settings for a specific product ID       | `guiv2examples.DeviceListExample/`   |
| 3    | **NavigationPage**         | Main navigation bar, at a named location (default: `BeforeNotifications`). The location name is the last compiler argument; an integer is an error. | `guiv2examples.NavigationExample/`   |
| 4    | **QuickAccessPane**        | Status bar icon that opens a full pane overlay       | `guiv2examples.QuickAccessExample/`  |
| 5    | **QuickAccessPaneCard**    | Card injected into the Controls or Switches pane     | `guiv2examples.CardExample/`         |

A single plugin can combine multiple integration types (e.g. a settings
page and a navigation page in one JSON file). A custom branding plugin
cannot: the compiler rejects a Branding integration together with
another integration, and gui-v2 does not enable a plugin that has both.

## Plugin Names

A plugin's name is `<AppId>.<PluginName>`, for example
`MyApp.MyPlugin`. Each part starts with a letter, and contains only
letters and digits, up to 32 characters. Pass the two parts to the
compiler as `--appid` and `--pluginname`. The directory does not have to
have the plugin's name. gui-v2 finds the plugin's translations only if
its `.ts` files are named `<AppId>.<PluginName>_<language>.ts`.

The examples use the app ID `guiv2examples`, and the plugins that the
unit tests load use `guiv2tests`. gui-v2 loads plugins with these app
IDs only in a Debug build, or when it runs a UI test (`--ui-test`). The
unit tests load them in any build.

## Building Plugins

All examples use `tools/gui-v2-plugin-compiler.py`. Requirements:
Python 3, and the Qt tools `lupdate`, `lrelease` and `rcc` in PATH.
The Branding examples need only Python 3.

```
cd examples/guiv2examples.SimpleExample/
python3 ../../tools/gui-v2-plugin-compiler.py \
    --appid guiv2examples \
    --pluginname SimpleExample \
    --plugintitle "Simple Example" \
    --settings SimpleExample_PageSettingsSimple.qml
```

This produces a `.json` file containing the compiled QML resources.

## Deploying to Device

On a GX device, gui-v2 loads only the plugins of the apps that
venus-extension-manager has turned on. To try a plugin, pack it into an app and add it, as
described in venus-extension-manager's [Building a GX app file](https://github.com/victronenergy/venus-extension-manager/blob/master/tools/README.md):
build `MyApp.gx-app` with `gx-app-build`, copy it to the GX device and run `vam add MyApp.gx-app`. An app is added turned off. Turn it
on in the GUI, as described in [App management](https://github.com/victronenergy/venus-extension-manager/blob/master/docs/app-management.md), or run
`vam enable MyApp`.
To remove it, see
[App management](https://github.com/victronenergy/venus-extension-manager/blob/master/docs/app-management.md), or run `vam remove MyApp`.

On a desktop build of gui-v2, copy the `.json` file into the `plugins`
directory next to the `venus-gui-v2` executable.

## Examples

### guiv2examples.SimpleExample (Type 1)

Minimal plugin with a single settings page. Appears under
Settings > Integrations > Manage apps, on the page of the plugin's app.

### guiv2examples.SimpleTrExample (Type 1)

Same as guiv2examples.SimpleExample but with French translations via
`.ts` files.

### guiv2examples.DeviceListExample (Type 2)

Injects custom pages into the device list for devices matching
product ID `0x106` (Skylla-i 24/100).

### guiv2examples.NavigationExample (Type 3)

Adds a page to the main nav bar with a brick icon. The page is a
`PluginPage` and imports only `Victron.GuiPlugins`. It draws four tiles
of battery, DC PV and DC system values, with `PluginPalette` colors and
text sizes, in a grid in landscape layout and a column in portrait
layout.

### guiv2examples.QuickAccessExample (Type 4)

Adds a brick icon to the status bar. Clicking it opens a full-screen
overlay pane (like the built-in Controls and Switches panes) with
battery, solar and pump cards, laid out and scrolled as in the Controls
pane. The pump card has a local toggle.

### guiv2examples.CardExample (Type 5)

Injects a compact dashboard card into the Controls pane showing
battery, solar, water, and a water pump switch alongside
the built-in ESS, EVCS, and inverter cards.

### guiv2examples.FullApiExample

Uses every type in `Victron.GuiPlugins`. See its README.txt.

### guiv2examples.BrandingExample

A custom branding plugin. The rules are in `.github/branding-plugins.md`.

### guiv2examples.BrandingMinimalExample

The smallest custom branding plugin. The rules are in
`.github/branding-plugins.md`.

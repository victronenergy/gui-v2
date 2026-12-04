# gui-v2 Plugin Examples

Example plugins demonstrating each integration type supported by the
gui-v2 plugin system. See each example's README.txt for build and
deploy instructions.

## Integration Types

| Type | Name                       | Where it appears                                     | Example                              |
| ---- | -------------------------- | ---------------------------------------------------- | ------------------------------------ |
| 1    | **PluginSettingsPage**     | Settings > Integrations > UI Plugins > *your plugin* | `SimpleExample/`, `SimpleTrExample/` |
| 2    | **DeviceListSettingsPage** | Device list settings for a specific product ID       | `DeviceListExample/`                 |
| 3    | **NavigationPage**         | Main navigation bar, at a named location (default: `BeforeNotifications`). The location name is the last compiler argument; an integer is an error. | `NavigationExample/`                 |
| 4    | **QuickAccessPane**        | Status bar icon that opens a full pane overlay       | `QuickAccessExample/`                |
| 5    | **QuickAccessPaneCard**    | Card injected into the Controls or Switches pane     | `CardExample/`                       |
| 7    | **Installer**              | Left-most status-bar icon that opens a dialog        | `InstallerExample/`                  |

A plugin with neither a Branding integration nor an Installer
integration can combine the other integration types, such as a settings
page and a navigation page, in one JSON file. A plugin with a Branding
integration or an Installer integration may contain only one of each
of those, and no other integrations. The compiler rejects a plugin that
also passes another integration option, and gui-v2 does not enable a
plugin that also has another integration type.

## Building Plugins

All examples use `tools/gui-v2-plugin-compiler.py`. Requirements:
Python 3, and the Qt tools `lupdate`, `lrelease` and `rcc` in PATH.
The Branding and Installer examples need only Python 3.

```
cd examples/SimpleExample/
python3 ../../tools/gui-v2-plugin-compiler.py \
    --settings SimpleExample_PageSettingsSimple.qml
```

This produces a `.json` file containing the compiled QML resources.

## Deploying to Device

```
scp MyPlugin.json root@venus.local:/tmp/
ssh root@venus.local
mkdir -p /data/apps/available/MyPlugin/gui-v2/
cp /tmp/MyPlugin.json /data/apps/available/MyPlugin/gui-v2/
ln -sf /data/apps/available/MyPlugin /data/apps/enabled/MyPlugin
svc -t /service/start-gui
```

To remove it, delete the symlink and restart. The files under
`available/` can stay.

```
ssh root@venus.local
rm /data/apps/enabled/MyPlugin
svc -t /service/start-gui
```

## Examples

### SimpleExample (Type 1)

Minimal plugin with a single settings page. Appears under
Settings > Integrations > UI Plugins.

### SimpleTrExample (Type 1)

Same as SimpleExample but with French translations via `.ts` files.

### DeviceListExample (Type 2)

Injects custom pages into the device list for devices matching
product ID `0x106` (Skylla-i 24/100).

### NavigationExample (Type 3)

Adds a page to the main nav bar with a brick icon. The page is a
`PluginPage` and imports only `Victron.GuiPlugins`. It draws four tiles
of battery, DC PV and DC system values, with `PluginPalette` colors and
text sizes, in a grid in landscape layout and a column in portrait
layout.

### QuickAccessExample (Type 4)

Adds a brick icon to the status bar. Clicking it opens a full-screen
overlay pane (like the built-in Controls and Switches panes) with
battery, solar and pump cards, laid out and scrolled as in the Controls
pane. The pump card has a local toggle.

### CardExample (Type 5)

Injects a compact dashboard card into the Controls pane showing
battery, solar, water, and a water pump switch alongside
the built-in ESS, EVCS, and inverter cards.

### FullApiExample

Uses the page types in `Victron.GuiPlugins`. It does not use `Installer`. See its README.txt.

### InstallerExample (Type 7)

A status-bar icon that opens a dialog with a logo, a company name, contact details and a QR code. See its README.txt.

### BrandingExample

A custom branding plugin. The rules are in `.github/branding-plugins.md`.

### BrandingMinimalExample

The smallest custom branding plugin. The rules are in
`.github/branding-plugins.md`.

### BrandingInstallerExample

One Branding integration and one Installer integration, and nothing else. The Branding file sets `color_brand`. The Installer file sets `icon`, `logo` and `title`. See its README.txt.

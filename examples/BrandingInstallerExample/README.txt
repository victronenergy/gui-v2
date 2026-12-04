BrandingInstallerExample
========================

One Branding integration and one Installer integration, and nothing
else. Branding.qml sets color_brand. Installer.qml sets icon, logo
and title. It does not add a page, a card, or a quick access pane.

The compiler rejects a plugin that has a Branding or Installer
integration together with any other integration. gui-v2 also does not
enable a plugin whose JSON contains that combination.


1) Build the plugin

  cd examples/BrandingInstallerExample/
  python3 ../../tools/gui-v2-plugin-compiler.py \
    --branding Branding.qml \
    --installer Installer.qml

This produces BrandingInstallerExample.json.

2) Deploy to device

  scp BrandingInstallerExample.json root@venus.local:/tmp/
  ssh root@venus.local
  mkdir -p /data/apps/available/BrandingInstallerExample/gui-v2/
  cp /tmp/BrandingInstallerExample.json /data/apps/available/BrandingInstallerExample/gui-v2/
  ln -sf /data/apps/available/BrandingInstallerExample /data/apps/enabled/BrandingInstallerExample
  svc -t /service/start-gui

3) Verify

Buttons and the selected navigation-bar tab use the orange brand color.
The left-most status-bar icon opens a dialog with the logo and the
title. Close dismisses it.

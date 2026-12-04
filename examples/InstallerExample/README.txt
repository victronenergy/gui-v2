InstallerExample - Type 7 (Installer) Plugin
==========================================

Adds a left-most status-bar icon. A press opens a dialog with a logo,
the company name, contact details and a QR code for the website. It
does not add a page, and it does not open a quick access pane.

The icons are transparent and single-color. gui-v2 colors them, so they
work in light and dark mode.


1) Build the plugin

  cd examples/InstallerExample/
  python3 ../../tools/gui-v2-plugin-compiler.py \
    --installer Installer.qml

This produces InstallerExample.json.

2) Deploy to device

  scp InstallerExample.json root@venus.local:/tmp/
  ssh root@venus.local
  mkdir -p /data/apps/available/InstallerExample/gui-v2/
  cp /tmp/InstallerExample.json /data/apps/available/InstallerExample/gui-v2/
  ln -sf /data/apps/available/InstallerExample /data/apps/enabled/InstallerExample
  svc -t /service/start-gui

3) Verify

The left-most status-bar icon is the square icon in portrait, and the
wordmark on a 5 inch or 7 inch screen. A press opens the dialog. Close
dismisses it.

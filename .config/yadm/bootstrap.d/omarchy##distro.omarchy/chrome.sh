#!/usr/bin/env bash
# Chrome runs stock: Omarchy's own prewarm service keeps it warm, so drop the units and launcher copies the Chromium setup left.
set -euo pipefail

APPS=${XDG_DATA_HOME:-$HOME/.local/share}/applications
UNIT_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user

for unit in chromium.service chrome.service; do
  if [[ -e $UNIT_DIR/$unit ]]; then
    systemctl --user disable --now "$unit" || true
    rm -v "$UNIT_DIR/$unit"
    systemctl --user daemon-reload
  fi
done

# A local copy shadows the packaged launcher and pointed at the proxy override.
rm -fv "$APPS/google-chrome.desktop"

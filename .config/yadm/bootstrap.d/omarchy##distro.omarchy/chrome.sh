#!/usr/bin/env bash
# Keep Chrome warm and route desktop launches through the user PATH.
set -euo pipefail

ASSETS_DIR=$(dirname "$(realpath "${BASH_SOURCE[0]}")")/assets
APPS=${XDG_DATA_HOME:-$HOME/.local/share}/applications
UNIT_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user

# Chromium's keep-alive unit, superseded when the browser moved to Chrome (2026-12-23).
if [[ -e $UNIT_DIR/chromium.service ]]; then
  systemctl --user disable --now chromium.service || true
  rm -v "$UNIT_DIR/chromium.service"
  systemctl --user daemon-reload
fi

command -v google-chrome-stable &>/dev/null || exit 0

# Preserve the packaged launcher and its actions while allowing a PATH override.
if [[ -f /usr/share/applications/google-chrome.desktop ]]; then
  desktop=$(mktemp)
  trap 'rm -f "$desktop"' EXIT
  sed 's|^Exec=/usr/bin/google-chrome-stable|Exec=google-chrome-stable|' /usr/share/applications/google-chrome.desktop >"$desktop"
  if ! cmp -s "$desktop" "$APPS/google-chrome.desktop"; then
    install -Dv --mode=644 "$desktop" "$APPS/google-chrome.desktop"
  fi
fi

if ! cmp -s "$ASSETS_DIR/chrome.service" "$UNIT_DIR/chrome.service"; then
  install -Dv --mode=644 "$ASSETS_DIR/chrome.service" "$UNIT_DIR/chrome.service"
  systemctl --user daemon-reload
  systemctl --user try-restart chrome.service
fi
if ! systemctl --user is-enabled --quiet chrome.service; then
  systemctl --user enable chrome.service
fi

#!/usr/bin/env bash
# Ring for each notification toast: Omarchy's daemon draws them silently (docs/omarchy.md).
set -euo pipefail

# `command -v a b c` succeeds when any one of them exists, so check each.
missing=()
for tool in busctl jq canberra-gtk-play; do
  command -v "$tool" &>/dev/null || missing+=("$tool")
done
if ((${#missing[@]})); then
  log warn "notification-sound needs ${missing[*]}"
  exit 0
fi

# PR #18747 moves the sound into the plugin; once it lands, Omarchy sounds arrivals itself.
PLUGINS=${OMARCHY_PATH:-/usr/share/omarchy}/shell/plugins/notifications
if grep -rqs 'canberra-gtk-play' "$PLUGINS"; then
  systemctl --user disable --now notification-sound.service &>/dev/null || true
  log warn "Omarchy sounds notification arrivals itself; disabled notification-sound, drop this step"
  exit 0
fi

ASSETS_DIR=$(dirname "$(realpath "${BASH_SOURCE[0]}")")/assets
INDEX=$HOME/.local/libexec/notification-sound
USER_SYSTEMD_DIR=${XDG_CONFIG_HOME:-$HOME/.config}/systemd/user
SERVICE=notification-sound.service

changed=false
if ! cmp -s "$ASSETS_DIR/notification-sound" "$INDEX"; then
  install -Dv --mode=755 "$ASSETS_DIR/notification-sound" "$INDEX"
  changed=true
fi
if ! cmp -s "$ASSETS_DIR/$SERVICE" "$USER_SYSTEMD_DIR/$SERVICE"; then
  install -Dv --mode=644 "$ASSETS_DIR/$SERVICE" "$USER_SYSTEMD_DIR/$SERVICE"
  systemctl --user daemon-reload
  changed=true
fi
# The running watcher keeps the script it started with, so a new sound needs the restart too.
if $changed; then
  systemctl --user try-restart "$SERVICE"
fi
if ! systemctl --user is-enabled --quiet "$SERVICE"; then
  systemctl --user enable --now "$SERVICE"
fi

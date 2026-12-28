#!/usr/bin/env bash
# Automatic brightness from the ambient light sensor and screen contents. The
# package is mise's (mise/conf.d/omarchy.toml##distro.omarchy, ADR-0102), so this
# step only enables it, and only where wluma can find something to drive. It
# ships a user unit and discovers the ALS and displays itself; the tracked
# wluma/config.toml only excludes the laptop keyboard backlight.
set -euo pipefail

command -v wluma &>/dev/null || exit 0
compgen -G '/sys/bus/iio/devices/*/in_illuminance_raw' >/dev/null || exit 0

if ! systemctl --user is-enabled --quiet wluma.service; then
  systemctl --user enable --now wluma.service
  log success "wluma enabled"
fi

# Omarchy's indicators widget loads only files from its own folder, so the bar toggle is linked
# into it. A path under /usr that pacman does not own is accepted here (docs/omarchy.md, wluma).
# https://github.com/omacom/omarchy/issues/8177; drop the link once plugins can add indicators
indicator=$HOME/.config/omarchy/indicators/Wluma.qml
link=/usr/share/omarchy/shell/plugins/bar/indicators/Wluma.qml
if [[ -e $link && ! -L $link ]]; then
  log warn "Omarchy ships its own Wluma indicator; drop ours and this link"
elif [[ -d ${link%/*} && $(readlink "$link") != "$indicator" ]]; then
  sudo ln -sfn "$indicator" "$link"
  log success "wluma indicator linked into the bar"
fi

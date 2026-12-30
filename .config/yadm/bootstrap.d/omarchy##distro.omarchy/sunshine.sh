#!/usr/bin/env bash
# Moonlight host. The package is mise's (mise/conf.d/omarchy.toml##distro.omarchy)
# and ships the user unit, so this step only enables it.
set -euo pipefail

command -v sunshine &>/dev/null || exit 0

unit=app-dev.lizardbyte.app.Sunshine.service
if ! systemctl --user is-enabled --quiet "$unit"; then
  systemctl --user enable --now "$unit"
  log success "sunshine enabled"
fi

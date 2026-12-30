#!/usr/bin/env bash
# The bar is drawn over a fullscreen window when Hyprland lifts its layer back
# above it (docs/adr/0057).
# https://github.com/omacom/omarchy/pull/17847; delete this step once it ships
set -euo pipefail
source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/lib.sh"

apply_omarchy_patch bar-hide-under-fullscreen.patch /usr/share/omarchy/shell/plugins/bar/Bar.qml 1

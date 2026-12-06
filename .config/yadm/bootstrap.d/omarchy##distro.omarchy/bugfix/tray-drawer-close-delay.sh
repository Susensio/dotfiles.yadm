#!/usr/bin/env bash
# The tray drawer collapses the instant the pointer leaves it, with no grace
# period, so every drift off the bar drops the icons and widgets mid-reach
# (docs/adr/0057).
# https://github.com/omacom/omarchy/pull/20441; delete this step once it ships
set -euo pipefail
source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/lib.sh"

apply_omarchy_patch tray-drawer-close-delay.patch /usr/share/omarchy/shell/plugins/bar/widgets/Tray.qml 1

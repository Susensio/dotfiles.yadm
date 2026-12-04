#!/usr/bin/env bash
# The Bluetooth panel labels devices by hardware name before their BlueZ alias, so a rename never shows.
# https://github.com/omacom/omarchy/pull/14657 (also #12114, #10191, #7837, issue #9603); delete this step once one ships
set -euo pipefail
source "$(dirname "$(realpath "${BASH_SOURCE[0]}")")/lib.sh"

apply_omarchy_patch bluetooth-alias-model.patch /usr/share/omarchy/shell/plugins/panels/bluetooth/Model.js 0
apply_omarchy_patch bluetooth-alias-panel.patch /usr/share/omarchy/shell/plugins/panels/bluetooth/Panel.qml 0

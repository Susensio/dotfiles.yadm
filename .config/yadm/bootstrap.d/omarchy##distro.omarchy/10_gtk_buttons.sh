#!/usr/bin/env bash
# No window buttons in GTK headerbars: the compositor closes windows.
set -euo pipefail

key=(org.gnome.desktop.wm.preferences button-layout)
[[ $(gsettings get "${key[@]}") == "':'" ]] || gsettings set "${key[@]}" ':'

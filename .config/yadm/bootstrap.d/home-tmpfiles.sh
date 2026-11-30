#!/usr/bin/env bash
# Run systemd-tmpfiles for the user at login, so ~/.config/user-tmpfiles.d tidies what apps recreate in $HOME.
set -euo pipefail

command -v systemd-tmpfiles &>/dev/null || exit 0
systemctl --user show-environment &>/dev/null || exit 0

if ! systemctl --user is-enabled --quiet systemd-tmpfiles-setup.service; then
  systemctl --user enable systemd-tmpfiles-setup.service
fi

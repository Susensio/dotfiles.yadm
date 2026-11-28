#!/usr/bin/env bash
# `asroot --yolo` runs this helper as root, so it lives root-owned outside the user's tree (docs/adr/0137-asroot-yolo-window.md).
set -euo pipefail

ASSETS_DIR=$(dirname "$(realpath "${BASH_SOURCE[0]}")")/assets
DEST=/usr/local/sbin/asroot-yolo-grant
sudo cmp -s "$ASSETS_DIR/asroot-yolo-grant" "$DEST" ||
  sudo install -Dv --owner=root --group=root --mode=755 "$ASSETS_DIR/asroot-yolo-grant" "$DEST"

#!/usr/bin/env bash
# Makes the omarchy container Omarchy the way its ISO does; run inside it as root.
# Read by the action and by ~/.config/yadm/bootstrap-ci-local.
set -euo pipefail

# The latest release is what the stable channel ships
tag=$(curl -fsSL -H "Authorization: Bearer $GH_TOKEN" \
  https://api.github.com/repos/basecamp/omarchy/releases/latest |
  sed -n 's/.*"tag_name": *"\([^"]*\)".*/\1/p')
raw=https://raw.githubusercontent.com/basecamp/omarchy/$tag
curl -fsSL -o /etc/pacman.conf "$raw/default/pacman/pacman-stable.conf"
curl -fsSL -o /etc/pacman.d/mirrorlist "$raw/default/pacman/mirrorlist-stable"
pacman-key --init
pacman-key --recv-keys 40DFB630FF42BCFFB047046CF0134EE680CAC571 --keyserver keys.openpgp.org
pacman-key --lsign-key 40DFB630FF42BCFFB047046CF0134EE680CAC571

# omarchy-settings seeds /etc/skel, so it goes in before the user exists
pacman -Syyuu --noconfirm omarchy-keyring omarchy-settings
mapfile -t packages < <(curl -fsSL "$raw/install/omarchy-base.packages" | grep -v '^#' | grep .)
# Boot hooks fail without a boot partition; check the packages landed instead
pacman -S --noconfirm --needed "${packages[@]}" omarchy sudo git || true
pacman -T "${packages[@]}" omarchy sudo git
useradd --create-home --uid 1000 --groups wheel dev
# `sudo -v` asks unless every rule for the user is passwordless, and wheel's is not
printf '%s\n' "dev ALL=(ALL) NOPASSWD: ALL" "Defaults:dev !authenticate" > /etc/sudoers.d/dev

# Omarchy's own modes for a root without btrfs and a user without a desktop session
OMARCHY_SNAPPER_CONFIGURE_TEST=1 omarchy-apply-system --install-user dev --first-install
sudo -u dev -H OMARCHY_SETUP_CONTEXT=provision-owner omarchy-provision-user --first-install
# yadm picks the Omarchy steps by this
grep -qx ID=omarchy /etc/os-release

loginctl enable-linger dev
for _ in $(seq 30); do [ -S /run/user/1000/bus ] && break; sleep 1; done

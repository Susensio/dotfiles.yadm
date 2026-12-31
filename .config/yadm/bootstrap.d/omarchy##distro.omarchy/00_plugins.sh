#!/usr/bin/env bash
# Install declared plugins this machine never had. One that was here and is gone was
# removed on purpose, so `maintenance` reports it instead (docs/adr/0148).
set -euo pipefail

command -v omarchy &>/dev/null || exit 0

config=$HOME/.config/omarchy
sources=$config/plugins.conf
[[ -f $sources ]] || exit 0
installed=${XDG_STATE_HOME:-$HOME/.local/state}/yadm/omarchy-plugins
mkdir -p "${installed%/*}"
[[ -e $installed ]] || touch "$installed"

while IFS=$'\t' read -r id url; do
  [[ -z $id || $id == '#'* ]] && continue
  [[ -n $url && $id =~ ^[A-Za-z0-9][A-Za-z0-9._-]*$ ]] || {
    log error "Invalid Omarchy plugin declaration: $id"
    exit 1
  }
  if [[ -e $config/plugins/$id || -L $config/plugins/$id ]]; then
    grep -Fxq -- "$id" "$installed" || echo "$id" >>"$installed"
    continue
  fi
  grep -Fxq -- "$id" "$installed" && continue
  log info "Installing Omarchy plugin $id"
  # Installs, then fails to rescan when no desktop session runs (SSH, TTY, CI)
  omarchy plugin add "$url" --yes || true
  [[ -f $config/plugins/$id/manifest.json ]] || {
    log error "Installed Omarchy plugin did not provide the declared id $id"
    exit 1
  }
  echo "$id" >>"$installed"
done < "$sources"

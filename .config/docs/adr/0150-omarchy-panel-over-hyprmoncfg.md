# ADR-0150: Set monitors from Omarchy's panel with per-monitor workspaces, instead of hyprmoncfg profiles and workspaces pinned across screens

Status: Accepted
Date: 2026-12-31
Supersedes: [ADR-0142](0142-keep-hyprmoncfg-over-station.md), [ADR-0083](0083-pinned-monitor-workspaces.md)

## Context

hyprmoncfg supplied monitor profiles switched on hotplug, and pinned workspaces 1–9 to the dock's main monitor and 10 to the side one.
Omarchy 4.6 gave its own panel saved arrangement, scale and mode per monitor, and gave each monitor its own block of ten workspaces.
hyprmoncfg had been off since 2026-12-23 to try the panel, and [ADR-0147](0147-omarchy-hyprland-as-library.md) allows one owner per feature.
The dock had not been tried when the owner chose to remove hyprmoncfg "for now".

## Decision

Omarchy's monitor panel owns arrangement, scale and mode, and its per-monitor workspaces stay as shipped.
The hyprmoncfg package, plugin, profiles and loader line are removed.

## Consequences

One tool fewer to update, and no generated file that overrides the monitor panel.
Super + digit acts on the focused monitor's own block, and Super + 0 no longer means the side monitor.
Accepted: layouts live in `~/.local/state/omarchy/monitors`, outside the dotfiles, and must be arranged once per dock.
The old dock layout, to arrange by hand: laptop (1.25) at 0,0; LG QHD (1.33) at 1536,-384; LG 4K (1.5) at 2616,-284.
Going back means the AUR package `hyprmoncfg-bin`, the `crmne.hyprmoncfg` plugin, and the profiles and loader line from the commit that added this record.


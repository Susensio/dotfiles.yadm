# ADR-0142: Keep hyprmoncfg, not Station, for monitor profiles

Status: Superseded by [ADR-0150](0150-omarchy-panel-over-hyprmoncfg.md)
Date: 2026-12-01

## Context

hyprmoncfg's panel felt clunky, and Station (`yakumy.station`, 4.5.3) looked like a more active replacement.
Station is a whole multi-monitor layer: display layout, workspace numbering, per-monitor bars, windows, colour matching, wallpapers and keybindings.
It registers as the shell's bar, so it replaces `omarchy.bar`; a third-party widget that needs its own service shows but does nothing there, because `serviceFor()` returns null on a replacement bar, unless its plugin adopts Station's bridge.
It owns workspace numbering and binds Super + digit, and its README says not to run it beside hyprmoncfg or a personal `workspaces.lua`, which is how [ADR-0083](0083-pinned-monitor-workspaces.md)'s pinning and `hypr/bindings.lua` work.
`omarchy-screens` keeps Omarchy's bar but had four commits since October.
The installed hyprmoncfg was behind: plugin 2.7.0 against 2.16.1, binary 1.28.0 against 1.30.1.
Both hyprmoncfg and Station were actively maintained on 2026-12-01; hyprmoncfg is the older and narrower of the two.

## Decision

hyprmoncfg stays the monitor-profile tool, updated rather than replaced, and Station is not adopted.
Omarchy's own bar stays, per [ADR-0083](0083-pinned-monitor-workspaces.md) and the bar widgets this desktop already depends on.

## Consequences

Profiles, hotplug and lid switching, and the pinned workspaces keep one owner.
Station's wallpaper, colour-match and window features are not available.
Revisit if hyprmoncfg stalls, if Omarchy lets a replacement bar reach plugin services, or if Station splits its monitor features from its bar.

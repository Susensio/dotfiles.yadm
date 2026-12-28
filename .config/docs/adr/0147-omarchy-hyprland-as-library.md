# ADR-0147: Use Omarchy's Hyprland config as a library, calling its actions and skipping replaced modules, instead of copying its lines or filtering its binds

Status: Accepted
Date: 2026-12-28

## Context

[ADR-0055](0055-hyprland-super-mirrors-tmux.md) turned Omarchy's bindings off and copied the lines it wanted to keep.
A review after the 4.6.2 update found the overrides sound but the copies drifting: the lid-open bind still ran the display step that Omarchy had since wrapped in a command that also wakes the lock screen, and the workspace keys used Hyprland's global numbers after Omarchy gave each monitor its own block of ten, so no digit reached a second monitor's workspaces.
Omarchy's agent console also stayed loaded, unbound, because Omarchy had off-switches only for bindings, gestures and the monitor panel's settings.

Weighed and rejected:

- Loading Omarchy's bindings and unbinding the clashes: every update could add keys nobody asked for.
- Wrapping `o.bind` while a stock file loads, to let through a list of keys: it patched Omarchy's internals, split each key across two files, and would have caught one of the two bugs.
- Requiring Omarchy's modules one by one instead of its `omarchy.lua`: new defaults and fixes would have stopped arriving in silence.

## Decision

Omarchy supplies what things do; this config decides how they are reached.

- Actions are called through Omarchy's highest-level command, helper or `o.*` function, never through a step inside one. Raw Hyprland dispatchers are for behaviour that belongs to this desktop.
- Defaults load whole, and single values are overridden after them.
- Keys and gestures are all defined here, with the stock sets off. A stock binding file may be required whole.
- A feature has one owner: adopted from Omarchy, or replaced here and its module skipped by marking it loaded in `hypr/hyprland.lua`.
- The monitor panel owns scale, mode and position; `hypr/monitors.lua` holds only what the panel cannot set.
- `maintenance` ([ADR-0096](0096-maintenance-report-from-tracked-links.md)) reports what changed in the Omarchy files opted out of, by the same check as theme templates and command overrides.

Per-monitor workspaces were adopted under the feature rule while the monitor panel was on trial in place of hyprmoncfg.

## Consequences

Defaults and fixes arrive by themselves, new keys never do, and `hypr/hyprland.lua` lists everything turned off.
The report changes nothing; a changed command reaches a key when someone reads the diff.
Accepted: `hypr/region-picker.lua` stays a copy, because Omarchy defines those binds inside its `utilities.lua`.
Skipping relies on Omarchy loading modules with `require` under the same names; a renamed module loads again, harmlessly.
Anything a skipped module provided on the side must be restated, as the pads' slide animation was.
Super + 0 no longer means the side monitor.
If hyprmoncfg returns, its generated file rebinds the workspace keys and [ADR-0083](0083-pinned-monitor-workspaces.md)'s pinning applies again.

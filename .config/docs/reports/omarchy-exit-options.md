# Omarchy exit options

Discussion summary, 2026-12. Web claims are unverified secondary sources unless noted.

## Problem

Omarchy (4.x, Lua Hyprland config) is liked for its CLI, looks, Quickshell bar, Hyprland handling, hardware compatibility layer, built-in tools (superwhisper, screenshots, QR) and simple menus.

Dislikes:

- Each update forces undoing things; the yadm bootstrap keeps patches.
- Updates install software unasked.
- Too much untested, vibe-coded functionality.

The friction is control over updates, not Arch or Omarchy's design.

## Facts gathered

- Omarchy is a layer on Arch: own ISO (4.5, ISO-only since June 2026), own kernel, and a package repo of 200+ team-built packages (Quickshell, Ghostty, even yay). Official Arch packages come via an Omarchy mirror about a month behind.
- Omarchy's documented design: user files load after defaults, so updates should not overwrite them. Our experience contradicts this; the audit below would show why.
- `archinstall` is the official Arch installer script and yields stock Arch. Calamares is the GUI installer used by EndeavourOS and CachyOS.
- EndeavourOS is near-vanilla Arch with a few helpers. CachyOS adds its own repos, kernel and defaults, so it is another opinionated layer.
- `Puskae/omarchy-cherrypick` ports Omarchy 4.0's Hyprland Lua configs and themes to CachyOS without the Omarchy runtime. Its author says it should work on EndeavourOS.
- Common migration paths in anecdotes: CachyOS + Hyprland + a shell, then plain Arch with a custom Quickshell setup; EndeavourOS; JaKooLit, ML4W, HyDE or end-4 dotfiles.

## Shells compared (GitHub API, 2026-12)

| Shell | Stars | Built on | Notes |
|---|---|---|---|
| Omarchy | ~48.6k | Quickshell | `omacom/omarchy` |
| end-4/dots-hyprland | ~16.9k | Quickshell | Whole-desktop dotfiles, AI widgets, heavy |
| Caelestia | ~13.8k | Quickshell | Animated panels, about 1.5 GB idle RAM reported |
| Noctalia | ~12.7k | Wayland + OpenGL ES, no Qt (current); v4 was Quickshell | `noctalia-dev/noctalia`, rewrite is young |
| DMS | ~9.4k | Quickshell + Go backend | GNOME-like taskbar; repo moved `AvengeMedia/DankMaterialShell` to `duxlabs-dev/dux-shell` |

Taste verdict:

- DMS is the best match (GNOME-like taskbar).
- Caelestia has too many visuals.
- Noctalia is too feature-heavy.
- end-4 is bloated.

## Open questions

- Who runs `duxlabs-dev` and why did DMS move? Check before trusting it.
- Does DMS or Caelestia work with the Quickshell build from Omarchy's repo (0.3.2.r7, vs 0.3.2 in `extra`)?

## Options

1. **Stay on Omarchy as upstream.** Convert each bootstrap patch into an override, an upstream PR, or a drop. Read the changelog and snapshot before updating. This keeps the funded development and hardware fixes.
2. **Fork or vendor.** Take the CLI, bar, Hyprland configs, themes and tools into your own repo, review each script and drop the rest. Run on Arch via `archinstall` (btrfs, snapper, limine). Pull upstream changes as diffs.
3. **Keep the Omarchy bar, borrow DMS ideas** (taskbar-style window list) in your own QML.
4. **Switch to DMS** on plain Arch, trialled first.

## Next steps

1. Audit the yadm bootstrap: count patches that could become overrides. Mostly overrides means option 1; mostly not means option 2.
2. Optionally trial DMS in a second user account after a snapper snapshot, or in a VM.
3. Decide, then delete this report or move findings into a topic doc.

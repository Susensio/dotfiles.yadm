# Omarchy

How these dotfiles live on an Omarchy laptop (Arch, Hyprland under uwsm), where Omarchy and yadm both want to own `~/.config`.
Written against Omarchy 4.0.4; the session environment is §8 of `environment-architecture.md`.

## Setting up a machine

Follow the README in `~/.github`, which covers the clone, restoring the configs Omarchy seeds through `/etc/skel`, and the bootstrap.
The bootstrap trims Omarchy's preinstalls itself ([ADR-0049](adr/0049-omarchy-preinstalls-mise-bootstrap.md)), so two Omarchy commands are not needed, and each breaks something a bootstrap rerun does not repair:

- `omarchy-remove-preinstalls` deletes mise's links in `~/.local/bin`, such as `claude` and `pi`.
  They come from the `system-install` task, which runs only when mise installs a tool; `mise run system-install` restores them.
- `omarchy-reinstall-configs` copies `/etc/skel` over the tracked configs.
  `yadm checkout -- ~/.config` restores them, after `yadm diff` to keep any local edit.

## Agent skills

Omarchy symlinks its skills into `$HOME`-relative agent roots: `~/.agents`, `~/.claude`, `~/.codex`, `~/.pi/agent`, `~/.hermes`, and later `~/.gemini/config`.
This layout rehomes the agents that take a config-directory variable and deletes those `$HOME` copies, leaving the skills in `~/.config/claude`, `~/.config/pi/agent`, `~/.config/hermes` and the generic `~/.config/.agents` ([ADR-0068](adr/0068-xdg-agent-skill-roots.md)).
`omarchy update` migrations recreate the `$HOME` links, so the post-update bootstrap removes them again.
Antigravity has no such variable, so the agent and its skill were removed instead; the installed Omarchy's migrations recreate `~/.gemini/config` links, and the skills step drops them unconditionally.
The `~/.codex` links get the same treatment since Codex and OpenCode were removed (2026-12-28).
Superwhisper's `setup-user` links its agent skill into the same `$HOME` roots; the skills step rehomes it into each installed agent's XDG skills root the same way (ADR-0068 Corrections), and warns about anything unknown left behind, so a new writer surfaces instead of accumulating.

## Agent accounts

Measured on `omarchy 4.5.0-3`, 2026-11-30; the upstream bug is [#20911](https://github.com/omacom/omarchy/issues/20911), see `STATE.md` for where the fix stands.

- The registry is `~/.local/state/omarchy/agents/accounts/<provider>.json`; added accounts get a home under `…/accounts/<provider>/<id>/` that holds only their login and symlinks `skills`, `hooks`, `settings.json`, `CLAUDE.md`, `history.jsonl` and the rest back to the primary home. Without a second account there is no registry and `omarchy agent account list` shows a synthetic `main`.
- The primary home is hardcoded to `~/.claude` (Claude's account file `~/.claude.json`), ignoring `CLAUDE_CONFIG_DIR`, because the variable is also how a launch selects an added account. This layout sets it to `~/.config/claude` ([`harness.md`](harness.md)), so an added account would link to an empty `~/.claude`, and the `claude` wrapper (`/etc/mise/conf.d/omarchy-agent-accounts.toml`) never picks an account while the variable is set.
- Omarchy's first sign-in runs with the variable unset, so a login made through the panel lands in `~/.claude`, which the registry calls "Main" and reads as signed out once that login is gone, while Claude Code itself runs from `~/.config/claude`.
- The usage collector (`omarchy-agent-usage-claude`) follows `CLAUDE_CONFIG_DIR`, so the agents icon shows the XDG home's limits even though the registry's Main is `~/.claude`; the two disagree about who "Main" is, which is harmless until a second account is added.
- Each account is one login per home, so two logins cannot be merged into one directory.
- `omarchy-agent-usage-update` runs the autoswitch after every usage refresh, so the widget's refresh interval is the rotation cadence; running sessions keep the account they started with.

On `omarchy 4.6.2-1` (read from the installed scripts, 2026-12-28) Omarchy moves the chosen Claude login into the primary home, but that home is still hardcoded to `~/.claude` and the wrapper still skips the choice while `CLAUDE_CONFIG_DIR` is set.

ai-usagebar 1.62.0 keeps showing the last reading when a fetch gets HTTP 429, with the error only in the tooltip and a 5-minute pause between tries.
If one account stays frozen, run `ai-usagebar usage`, then `claude auth status` with that account's `CLAUDE_CONFIG_DIR`; signing in again fixed `sn` on 2026-12-28.

## Keybindings

`hypr/hyprland.lua` turns Omarchy's stock bindings off and `hypr/bindings.lua` defines this desktop's own ([ADR-0055](adr/0055-hyprland-super-mirrors-tmux.md)), so Omarchy's manual and its agent skill's examples name keys that do nothing here.
What each part of the Hyprland config may take from Omarchy is [ADR-0147](adr/0147-omarchy-hyprland-as-library.md): call its commands and `o.*` functions, override its defaults, own every key and gesture, and skip a replaced module in the list in `hypr/hyprland.lua`.
`maintenance` reports when an update changes an Omarchy file replaced here, whether Hyprland module, theme template or command, until `maintenance --ack-stock` records it as reviewed.
Each monitor has its own workspaces 1-10 (Omarchy's `monitor-workspaces.lua`), numbered in blocks of ten, so the third workspace of the second block is Hyprland's 13.
The letters are in [`keybinds.md`](keybinds.md); `omarchy menu keybindings --print` lists the live set.

## Omarchy writes into tracked files

Several Omarchy commands edit files yadm tracks, so a `yadm diff` after them is expected, not drift:

- `omarchy update` runs migrations that edit the tmux and herdr configs, among others.
  Omarchy has a `post-update` hook but no pre-update one; review the diff by hand.
  The post-update hook reruns `yadm bootstrap`, which reapplies what the update undid.
  A second post-update hook runs `maintenance --new` and, when it finds something it has not reported before, sends a notification that opens `pi /maintenance` ([ADR-0096](adr/0096-maintenance-report-from-tracked-links.md)); `maintenance` alone prints the full report.
  An update can also re-ship Omarchy's stock `hypr/looknfeel.lua` template over the user override (the 2026-11-05 update did): restore it from git if `rounding = 5` or `dim_inactive` vanish.
- A theme switch writes `omarchy/theme.name` and the Herdr theme name in `herdr/config.toml` and `herdr/scratchpad.toml` (§Theme templates).
- The editor menu writes `EDITOR` into `environment.d/tools.conf` ([ADR-0047](adr/0047-helix-canonical-editor-name.md)).
- The text-size slider (`omarchy display text size`) sets three things at once: `[font] base-size` in `omarchy/shell.toml`, the font size in `foot/foot.ini`, and GTK's `text-scaling-factor` in dconf, which is not tracked.

After `yadm pull`, the `post_pull` hook reruns the bootstrap, which changes nothing when there is nothing to do ([ADR-0111](adr/0111-rerun-checked-by-state-logins-warn.md)).
Reaching this machine or `nuc` from another is in [access.md](access.md).

## Theme templates

`omarchy/theme.name` records the selected theme slug in yadm: the `theme-set.d/record-theme` hook updates it on a normal theme switch, so commit that change to carry the choice to another machine ([ADR-0070](adr/0070-omarchy-theme-selection-hook.md)).
Bootstrap selects it through Omarchy when the current theme is absent or different; a headless first run applies the background link and renders files for the next login without retinting running applications.
Omarchy renders `omarchy/themed/` into `~/.local/state/omarchy/current/theme`, state yadm ignores, only during a theme set ([ADR-0052](adr/0052-direct-omarchy-tmux-palette.md)).
Hyprland cannot read `colors.toml` at load time, so `hypr/zen.lua` requires the rendered `hypr-palette.lua`, and a clone that predates the template fails its config rather than merely losing styling.
`bootstrap.d/omarchy/00_theme.sh` re-renders whenever a tracked or update-refreshed template, or the current theme's `colors.toml`, is missing from the theme directory or newer than its render; it reloads Hyprland after (headless rendering skips Omarchy's reload) and stays silent when nothing is stale.
`themed/shell.toml.tpl` pins only the bar surface to the theme's `darker_background`, shadowing the stock shell template that renders every other surface; a machine-level `omarchy/shell.toml` key would win over the rendered file.
`themed/pi.json.tpl` renders the stock Pi template's roles from other colors: tool titles and syntax variables from the foreground, links from the theme's blue, tool output from a foreground/bright-blue mix, and the running and finished tool boxes from the theme's green and cyan, leaving the accent to Pi's prompt and spinner rather than to every panel and border.
Herdr has no theme file, so the `theme-set.d/herdr` hook writes `[theme] name` into the tracked `herdr/config.toml` and `herdr/scratchpad.toml`: the built-in a user theme names in its `herdr.theme`, a mapped built-in for a stock theme, otherwise `terminal` ([ADR-0099](adr/0099-herdr-builtin-theme-per-omarchy-theme.md)).
Hermes Desktop paints its xterm.js panes with VS Code's palette and reads no theme file, so `bin/omarchy-palette` carries its ANSI slots over OSC 4 instead: the `theme-set.d/palette` hook pushes them to the panes already open, and `fish/conf.d/30_omarchy_palette.fish` adopts them on a new one, which is the only way a tab opened after a switch gets them. OSC 11 stays out because the pane owns its surface.
Telegram Desktop (`pacman:telegram-desktop` in `mise/conf.d/omarchy.toml##distro.omarchy`, a `Super + Alt + M` pad beside WhatsApp's `Super + M`) takes a colors-only `.tdesktop-theme` text file: `themed/telegram.tdesktop-theme.tpl` renders the theme's roles onto its palette constants (unlisted ones fall back to Telegram's day palette, hence the long list), and the `theme-set.d/telegram-theme` hook copies the render to `~/.local/share/TelegramDesktop/omarchy.tdesktop-theme`.
Pick that file once in Telegram's Settings → Chat background → Choose from file; Telegram reloads the path it was given at every launch, so later theme switches arrive on the next start. The headless bootstrap render skips hooks, so on a fresh machine run `omarchy/hooks/theme-set.d/telegram-theme` once to create the file before picking it.
Telegram watches the picked path with `QFileSystemWatcher` and reapplies it on change, so a running instance retints too; the hook therefore copies in place rather than renaming over the file, which would drop the watch after the first switch.
The pick itself stays manual: the path registration lives in Telegram's encrypted theme file, keyed from `settingss`, so writing it declaratively means crafting encrypted, version-shaped settings while Telegram is quit — machinery this repo has already declined for app-owned settings (the Hermes entry in `BACKLOG.md`), here with login state in the blast radius.
Running Pi sessions once missed `omarchy-theme-set-pi`'s atomic replace of their theme file, because Bun's `fs.watch` reported a rename only under the temporary file's name ([oven-sh/bun#36328](https://github.com/oven-sh/bun/issues/36328), fixed in Bun 1.4.0); a `theme-set.d/pi` hook touched the file again to trigger the reload.
Pi 1.5.0's release binary is built on Bun 1.4.4 ([PR #11319](https://github.com/earendil-works/pi/pull/11319)), so the hook was dropped on 2026-11-05 without a live theme-switch test; if a running Pi stops following theme changes, restore it from git history.
The step renders files only: running apps retint through Omarchy's theme-set hook, and the rest of what a theme ships — backgrounds, icons — still arrives only with a theme set, so editing one of those wants an explicit `omarchy-theme-refresh`.

## Clipped text in GTK4 apps

GTK's GPU renderers cut the top pixel row off small text, most visibly on flat-topped characters such as `5`, `7`, `B` and `P`: GTK sizes text from unhinted outlines, then draws it hinted.
Measured in Resources' captions with JetBrains Mono at scale 1.25, 2026-12-30 (GTK 4.24.2, cairo 1.18.6): the GPU drew about a third of that row, and matched the Cairo renderer once hinting was off.
Any GTK4 app can show it, since `themed/gtk-4.0.css.tpl` gives them all the monospace font; only Resources was checked.
Super + Escape therefore starts Resources with `GSK_RENDERER=cairo`; other apps keep the GPU, because Cairo draws on the CPU.
If it shows in more apps, point the template's `font-family` at a fontconfig alias for `monospace` with `hinting` false and `hintstyle` `hintnone`: tested, it cures the clipping without touching the terminal.

Upstream, as of 2026-12-30:

- [gtk#8395](https://gitlab.gnome.org/GNOME/gtk/-/issues/8395) is this bug, reproduced there with the same font, scale and compositor; [gtk#7400](https://gitlab.gnome.org/GNOME/gtk/-/issues/7400) is the older thread that collects duplicates.
- A GTK maintainer pointed to cairo for the fix: [cairo!687](https://gitlab.freedesktop.org/cairo/cairo/-/merge_requests/687) merged on 2026-11-24 and is not in a release, [cairo!686](https://gitlab.freedesktop.org/cairo/cairo/-/merge_requests/686) is a draft.
- [gtk!10781](https://gitlab.gnome.org/GNOME/gtk/-/merge_requests/10781), a fix on the GTK side, was closed as not GTK's bug; its author measured that the cairo changes do not cure the related [gtk#8340](https://gitlab.gnome.org/GNOME/gtk/-/issues/8340), so retest rather than trust the release notes.

## Streaming to the TV

Sunshine streams to Moonlight on the TV from a virtual screen named `TV` that exists only during a session: `global_prep_cmd` in `sunshine/sunshine.conf` runs `~/bin/sunshine-screen` on start and quit, sized to what the client asks for.
Measured on Hyprland 0.57.2 and Sunshine 2026.914, 2026-12-27:

- The name is fixed because Hyprland's own `HEADLESS-N` counts up on every creation, and Omarchy keeps scale, position and workspace block by name.
- `hyprctl output` exits 0 on failure, and Sunshine silently streams the laptop panel when `output_name` matches nothing, so the script checks that the screen exists and fails the session otherwise.
- Sunshine runs the undo when the session is quit, not when the client only disconnects, so the screen survives a dropped connection.
- UFW drops incoming connections, so each network needs its own rule for TCP 47984, 47989, 48010 and UDP 47998-48000, 48002, 48010; those rules are machine state, not tracked.
- Turn the laptop panel off by hand (Toggle laptop display) before launching a game: with both on, GTA IV took the panel's resolution (2026-12-28).
  Whether this cures it is untested.

## Third-party shell plugins

`omarchy/plugins.conf` declares the source of each marketplace plugin, one `id<TAB>git-url` line; the clones themselves stay untracked under `omarchy/plugins/`, and placement and enablement stay in `omarchy/shell.json` ([ADR-0148](adr/0148-omarchy-plugin-list-by-comparison.md)).
After adding or removing a plugin, edit that list and the matching line in `omarchy/.gitignore`; `maintenance` reports a clone and a declaration that disagree and prints the lines to change ([ADR-0148](adr/0148-omarchy-plugin-list-by-comparison.md)).
`bootstrap.d/omarchy/00_plugins.sh` only reads the list: it installs a declared plugin this machine never had, and leaves one that was removed here alone (`~/.local/state/yadm/omarchy-plugins` remembers which it has seen).
Locally authored plain-file plugins remain trackable beside the ignored clones: add their files to yadm explicitly, including copies created by `omarchy plugin clone`.
A newly installed plugin still needs a shell restart to appear.
`omarchy update` does not update marketplace plugins; `omarchy/hooks/post-update.d/plugins.hook` runs `omarchy plugin update --yes` after it ([ADR-0143](adr/0143-auto-update-plugins-post-update.md)).
Editing a plugin's code does not reach the widget the bar is already showing: the shell logs `Local plugin changed, reloading: <id>` and recompiles the plugin, but the mounted bar instance survives, and `omarchy-shell shell rescanPlugins` does not replace it — only `omarchy restart shell` does.
Verified 2026-09-30 with a `Component.onCompleted` marker in a plugin's bar widget: the reload line appeared and the marker never fired.

## Overriding Omarchy commands

Omarchy's `default/hypr/envs.lua` puts `/usr/share/omarchy/bin` first on `PATH` for everything Hyprland starts, and its `autostart.lua` imports that into the user manager, so a wrapper in `~/bin/overrides` would never be reached in the session.
`hypr/hyprland.lua` therefore puts the session's own `PATH` back after loading Omarchy's defaults; drop those lines once [#13351](https://github.com/omacom/omarchy/pull/13351) ships.
`bin/overrides/omarchy-agent` starts an agent opened from `$HOME` in the focused terminal's directory, else `~/Projects`, where Omarchy uses `~/Work` ([ADR-0053](adr/0053-projects-for-omarchy-agents.md)).
`bin/overrides/omarchy-theme-set-tmux` disables Omarchy's tmux retint; `omarchy-theme-set` runs its updaters through `bash -lc`, so the override is reached, and the theme-set hook owns that work instead ([ADR-0075](adr/0075-omit-omarchy-tmux-updater.md)).

## Notification sound

Omarchy's notification daemon draws every toast and plays no sound, so `bootstrap.d/omarchy##distro.omarchy/notification-sound.sh` installs `~/.local/libexec/notification-sound`, run by `notification-sound.service` for the graphical session ([ADR-0141](adr/0141-notification-sound-watcher.md)).
It watches the `Notify` call on the session bus and plays the sound theme's arrival event through `canberra-gtk-play`, honouring the sender's `sound-name` and `suppress-sound` hints, ringing a burst once half a second after it settles and a stream that never settles at most every 1.5 s, and staying silent while `quiet.json` reports Do Not Disturb.
Every app's toast rings, Hermes Desktop's session-finished notices among them, because the shell is the only route to the screen.
The sound is selected in three places, cheapest first:

- `event=` at the top of `assets/notification-sound` names the theme event (default `message-new-instant`); `sound=` takes a file path instead and then wins over a sender's `sound-name`, and `window`/`limit_ms` set the debounce.
  Rerunning the step installs the edited script and restarts the service.
- Any sender can pick the event with the `sound-name` hint, or refuse the sound with `suppress-sound`, without touching this repo.
- The theme itself: an `index.theme` and `stereo/<event>.oga` under `~/.local/share/sounds/<theme>`, selected with `gsettings set org.gnome.desktop.sound theme-name <theme>`, changes what every event resolves to.

A candidate event can be tried with `canberra-gtk-play -i <event>`; `/usr/share/sounds/freedesktop/stereo` lists the stock ones.
The step disables the service and exits once Omarchy's own plugin sounds an arrival ([PR #18747](https://github.com/omacom/omarchy/pull/18747)), which it recognises by `canberra-gtk-play` in `Service.qml`.

## Dictation (Superwhisper)

Superwhisper's cloud model is the dictation backend (`omarchy/defaults/dictation`), chosen on 2026-11-05 for its English and Spanish detection.
On 2026-12-04 `auto` mixed both languages inside English recordings and the CLI cannot limit detection to a pair, so the language is pinned to `en` and each start sets the language first: Insert and Shift + Insert set `en`, `Alt +` the same keys set `es`.
The language stays on the last one used until the next start, so Superwhisper's own shortcut follows it.
AltGr + Insert is the one-handed spelling of Alt + Insert: keyd sends it as Alt + Insert, because Superwhisper's generated `shortcuts.lua` stops any recording when Right Alt (evdev 100) is released, assuming Omarchy's stock Right Alt push-to-talk; a Hyprland bind on `MOD5` stopped the hold on that release (measured 2026-12-15).
AltGr + Shift + Insert is not a Spanish toggle: `rightalt = oneshot(altgr)` is what makes tap AltGr, then `n` write ñ, and the next key press, here Shift, consumes the oneshot, so the chord arrives as Alt + Insert (push-to-talk). Keyd composites (`[altgr+shift]`) need AltGr as a held layer, and `overload` or `overloadt2` made the result depend on how fast the chord was pressed (measured 2026-12-22); the toggle is Left Alt + Shift + Insert only.
Voxtype was dropped then: Whisper picks one language token per clip, which forced a per-language key (`base.en` on Insert, multilingual `small` on Alt + Insert) and still wrote English speech in Spanish; its measurements are in this file's history before that date.
`hypr/bindings.lua` calls `omarchy-dictation`, so the backend can change without rebinding: Insert holds to record, Shift + Insert toggles a latched session.
Superwhisper keeps a native toggle of its own because it refuses to save with none (`Keep at least one recording shortcut`), so Omarchy's installer and migration `1793477875` move it to `Ctrl + Alt + Space`; `superwhisper shortcuts pause on` accepts the command and leaves it bound in 1.3.1.
The settings window names a dictation key from its bind description alone, since a Hyprland Lua bind exposes only `__lua` and an index, so the Insert labels keep Omarchy's stock strings (`Toggle dictation`, `Start dictation (push-to-talk)`) and anything else falls to the taken list rather than the push-to-talk field.
Omarchy's own Alt + Space and Right Alt keys stay unbound, since `hypr/hyprland.lua` skips its dictation bindings (ADR-0055).
`mise/conf.d/omarchy.toml##distro.omarchy` declares `superwhisper-bin`; pacman does not run its per-user setup, so `bootstrap.d/omarchy##distro.omarchy/superwhisper.sh` runs `omarchy-install-dictation-superwhisper --background` once, where `superwhisper.service` is not yet enabled.
That setup links the vendor's bar panel and agent skill into this tree; the panel link is ignored, and the skill link is rehomed into each installed agent's XDG skills root by the skills bootstrap step (ADR-0068 Corrections), because setup-user and Omarchy's migrations keep rewriting the `$HOME` copies.

Measured speed, quality and fallback behaviour of its modes are in [dictation.md](dictation.md).

## Patching Omarchy bugs

A bug in an Omarchy system file that has a PR upstream gets a step in `bootstrap.d/omarchy/bugfix/`, one per PR, linking it ([ADR-0057](adr/0057-omarchy-bugfix-patch-steps.md)).
Each step sources `lib.sh` and passes its patch filename; the helper resolves it from its own `patches/` directory.
A file the PR adds goes in `files/` and is installed into the user's tree, where its packaged counterpart would land or be shadowed, never under `/usr`: pacman refuses an update that ships a path an unowned file already occupies ([ADR-0082](adr/0082-omarchy-bugfix-added-files.md)).
Once the package ships that path, the step removes its untouched copy and warns.
`omarchy update` restores the unpatched files, and its `post-update.d/00_yadm-bootstrap.hook` reruns the bootstrap to patch them again.

`omarchy-brightness-keyboard` saves the level for one blank/restore cycle since 4.5 ([#15908](https://github.com/omacom/omarchy/pull/15908)), which fixed the stale off value of [issue #10767](https://github.com/omacom/omarchy/issues/10767), so the `keyboard-backlight-restore` step carrying [PR #10364](https://github.com/omacom/omarchy/pull/10364) was dropped.
Accepted gap until [#10366](https://github.com/omacom/omarchy/pull/10366) ships, which #10364 was closed in favour of: a brightness change made on the lock screen is overwritten by the saved level on wake.
On 2026-09-30 a suspend-then-hibernate session resumed with the keyboard light off, but the journal showed only suspend cycles, not hibernation; the hibernate-only hook did not act.
The session snapshot `/run/user/1000/omarchy-keyboard-backlight-dell::kbd_backlight` held only a newline (mtime 2026-09-29 09:15), so `restore` passed an empty value to `brightnessctl`, which rejects it and leaves the snapshot in place; `omarchy-system-wake` masks that failure with its final successful command.
The writer was a test, not the session: at 09:15:06 upstream's `system-sleep-ownership-migration-test.sh`, run from the PR #13729 worktree, stubbed only `brightnessctl` (empty stdout, exit 0), so the new hook's real `omarchy-brightness-keyboard off` saved that empty read into the host's `XDG_RUNTIME_DIR`; the failing assertion in the same run and the stub's replacement 26 s later (PR commit `996da554`) confirm it.
The malformed snapshot was removed; a test that runs Omarchy commands must stub them or set its own `XDG_RUNTIME_DIR`.

The `keyboard-backlight-hibernate` step was dropped on 2026-11-23: the installed hook already calls `omarchy-brightness-keyboard off` before hibernating and `restore` after resume (checked against `omarchy 4.5.0-3`), so the patch no longer applies; plain suspend is untouched by it.
The hook covers the laptop's `*kbd_backlight*` LED only: the Logitech MX Keys backlight is firmware-managed, creates no such LED node and its own brightness keys emit no input event, so it stays out of this handling ([ADR-0085](adr/0085-mx-keys-backlight-out-of-scope.md)).

`bugfix/nightlight-schedule-refresh.sh` fixes [issue #8286](https://github.com/omacom/omarchy/issues/8286): the bar's night light indicator missed hyprsunset's scheduled switches, so it re-probes a second past every minute, when hyprsunset lands them.
A temperature set with raw `hyprctl` shows in the bar within a minute; Omarchy's toggle still updates it at once.

The `pi-theme-agent-dir` step was dropped on 2026-11-23: the packaged `omarchy-theme-set-pi` already honours `PI_CODING_AGENT_DIR` (checked against `omarchy 4.5.0-3`). [Issue #13691](https://github.com/omacom/omarchy/issues/13691) is still open for the skills-link half.

`bugfix/power-discharging.sh` applies [Omarchy PR #13016](https://github.com/omacom/omarchy/pull/13016): the power panel treats a battery still discharging after a plug-change settle window as draining, even when a stale USB-C source keeps UPower's global `onBattery` false.

`bugfix/bluetooth-alias.sh` applies [Omarchy PR #14657](https://github.com/omacom/omarchy/pull/14657): the Bluetooth panel labels a device by its BlueZ alias before its hardware name ([issue #9603](https://github.com/omacom/omarchy/issues/9603)).
[#12114](https://github.com/omacom/omarchy/pull/12114), [#10191](https://github.com/omacom/omarchy/pull/10191) and [#7837](https://github.com/omacom/omarchy/pull/7837) are rival fixes, so drop the step when any of them ships.
Of those, only #14657 and #7837 keep an alias such as "Speaker" from matching the built-in sink by label.

`quickshell` is built locally from [omarchy-pkgs#5098](https://github.com/omacom/omarchy-pkgs/pull/5098) (`028fadc`, pkgrel 17): its one-line `bluetooth-adapter-resync.patch` re-reads the BlueZ adapter after the `InterfacesAdded` snapshot, so the Bluetooth panel no longer latches `Powered: false` when the adapter is re-added while powering up on resume ([issue #7573](https://github.com/omacom/omarchy/issues/7573), upstream [quickshell#1156](https://github.com/quickshell-mirror/quickshell/pull/1156)); `omarchy restart shell` was the only cure.
That PR was closed on 2026-12-25 as a duplicate of the still open [#1852](https://github.com/omacom/omarchy-pkgs/pull/1852), which carries the same patch; drop the local build once #1852 ships.
Rebuild: clone omarchy-pkgs, fetch `refs/pull/5098/head`, checkout the PR commit, `makepkg` in `pkgbuilds/quickshell/` (makedepends cli11, qt6-shadertools, vulkan-headers), install the built package with `asroot pacman -U`, then `omarchy restart shell`.
A Qt ABI update can reject the local binary (the PR author hit this under Qt 6.12), which is the rebuild trigger; pkgrel 17 keeps `pacman -Syu` from replacing it only until Omarchy publishes pkgrel 18, which its recipe already reached without the patch (checked 2026-12-28): from then on the panel can latch off after resume again, and a rebuild needs that recipe plus the patch at a higher pkgrel.

`bugfix/tray-drawer-close-delay.sh` applies [Omarchy PR #20441](https://github.com/omacom/omarchy/pull/20441): the tray drawer collapsed the instant the pointer left it, so a drift off the bar dropped the app icons and the widgets dragged into the `tray` section mid-reach.
It now waits a second before collapsing, and a pointer back inside cancels the wait, as does a menu holding it open.
The PR was still open and its CI red when the step was added, so check it before dropping the step.

`bugfix/bar-hide-under-fullscreen.sh` applies [Omarchy PR #17847](https://github.com/omacom/omarchy/pull/17847): the bar stops drawing while a fullscreen window covers it, where Hyprland can lift its layer back above the window ([issue #20661](https://github.com/omacom/omarchy/issues/20661), seen over Big Picture on `TV`).
[#24262](https://github.com/omacom/omarchy/pull/24262) is a rival fix, so drop the step when either ships.

## No XCompose

fcitx5 ran only to resolve `~/.XCompose`, and those sequences were unreachable anyway: Omarchy's `default/hypr/input.lua` sets `kb_options = compose:caps,...` (`omarchy:shift_caps_compose` by 4.5), so Caps was Multi_key, while `keyd` shadows it with `overload(caps, esc)` before xkb sees it.
`hypr/input.lua` clears `kb_options`, so Caps is Caps and keyd's both-Shifts toggle is the only Caps Lock; both xkb's `shift:both_capslock_cancel` and the compose sequences are gone.

Two halves, kept together: `environment.d/10-omarchy-fcitx.conf##distro.omarchy` is a symlink to `/dev/null`, which `environment.d(5)` gives complete precedence by filename over `/usr/lib/environment.d/10-omarchy-fcitx.conf`, and `bootstrap.d/omarchy##distro.omarchy/fcitx5.sh` disables the unit.
Neither file is Omarchy-specific on its own, so the alternate scopes both to Omarchy per [ADR-0080](adr/0080-omarchy-alternate-scope.md).
The step is needed only for the unit: migration `1785167800` supervises it with `Restart=always` and re-enables it on every `omarchy update`, which the post-update bootstrap then undoes.
It also deletes the `~/.XCompose` the installer writes, which nothing can type.
`omarchy dev unlink fcitx5` and removing the packaged file were rejected: the file is owned by `omarchy-settings`, so a local deletion is a keeps-it-correct check against package state ([ADR-0049](adr/0049-omarchy-preinstalls-mise-bootstrap.md)) and comes back on every update.

## Editor

uwsm keeps `EDITOR=omarchy-launch-editor --inline` for the session ([ADR-0051](adr/0051-keep-uwsm-editor-launcher.md)); `SUDO_EDITOR` follows the editor picked in Omarchy's menu.
Tools that match `EDITOR` against a list of known editors, like lazygit's edit presets, cannot recognise the launcher and need the editor named in their own config.
Text files opened from a file manager follow the same pick through `omarchy-launch-editor.desktop` ([PR #7446](https://github.com/omacom/omarchy/pull/7446)); a GUI pick changes that handler but not `EDITOR`.

## Distro detection

yadm alternates such as `##distro.omarchy` and `##distro_family.arch` read `/etc/os-release`, which says `ID=omarchy`, `ID_LIKE=arch`.
An installed `lsb_release` takes precedence and would change what they match.

## Floating window titlebars

Omarchy 4.6 loads the `omarchy-hyprland-titlebars` (hyprbars) plugin and tags every window, so each floating window gets a titlebar with close, tile, maximise and minimise buttons.
The package is removed (2026-12-27); `default/hypr/workspace-modes.lua` skips the titlebars when `/usr/lib/omarchy-hyprland-titlebars/titlebars.so` is missing.
A `hyprbars:no_bar` rule or `enabled = false` is the lighter way to turn them off, but `enabled` does not hold: Omarchy sets it true again on each load, after the user config.
`mise/conf.d/omarchy.toml` declares it `absent`, so `mise bootstrap --only packages` removes it again if an update reinstalls it.

## Chrome

Chrome is the browser since 2026-12-23 (Omarchy's 4.6 offer to leave Chromium; the switch does not copy the profile, so sync restores it).
`chrome.service`, installed by `bootstrap.d/omarchy/chrome.sh`, keeps it warm through the popup proxy below; Omarchy's `omarchy-browser-prewarm.service` skips a wrapped browser and exits.
It waits for the notification server first, because Chrome started without one draws its own notification windows until it restarts.
`chrome-flags.conf` is tracked directly: Omarchy's stock file plus `--force-device-scale-factor=0.8`; Chromium's OAuth flags are not needed by Chrome.
Chromium was removed on 2026-12-27 and its profile on 2026-12-31.
Set **Page zoom → 125%** manually in `chrome://settings/appearance`; later zoom changes stay in the browser's profile and are not managed by bootstrap.

### Interface size

The size flag multiplies the monitor's scale, and the product decides whether tab icons are sharp (measured 2026-12-31, Chrome 159, laptop panel at 1.25).
Up to 1.2 in total Chrome stretches the 16 px icon, above it shrinks the 32 px one; the limit is a constant in its source, with no flag.

| Flag | Page zoom | Tab icons | Tabs and menus | Pages |
|---|---|---|---|---|
| **0.8** (in use) | 125% | sharp, drawn 1:1 | 11% smaller | 11% smaller |
| 0.8 | 150% | sharp | 11% smaller | 7% bigger |
| 0.9 (until 2026-12-31) | 125% | soft | reference | reference |
| none (Omarchy's stock file) | 110% | sharp | 11% bigger | 2% smaller |

To change it, edit the flag, restart Chrome and set the page zoom by hand.
On a monitor with another scale the products differ, so icons may be soft there; not tested on the dock.

- Keep **Use system title bar and borders** on: Chrome's own frame adds a shadow margin that lands between pixels at some sizes and softens the whole window.
- `--disable-features=WaylandFractionalScaleV1` does not help: Chrome then fills the window only at a flag of exactly 2, which looks like no flag at all, and other values leave an empty strip.
- Untried: teaching the wl-relabel proxy to report a 200% screen, which should keep 0.9 with sharp icons at about 2.5 times the pixels.

### Login popups

Login popups share the main window's Wayland app ID, so Omarchy's forced browser tiling tiles them.
`~/bin/overrides/google-chrome-stable` runs Chrome through [wl-relabel](https://github.com/valentin-morice/wl-relabel), whose `wl-relabel/rules.toml` renames windows with a small minimum width to `chromium-popup`, and `hypr/windows.lua` floats those.
On 2026-12-30 (Chrome 159, wl-relabel 0.1.1) popups floated, `about:blank` ones too, and slow pages and links opened in a new window stayed tiled.
The rule sets the size because popups otherwise opened at half the screen, not the size the site asked for.

- A title rule does not work: any window whose page is slow to load also starts as `Untitled - Google Chrome` (measured 2026-12-30), and Hyprland does not expose the minimum size.
- The first Chrome process of a profile must go through the proxy, so a change takes effect when Chrome restarts, and the local desktop entry must keep `Exec=google-chrome-stable` without a path.
- The proxy carries Chrome's Wayland connection for its lifetime: if it dies, Chrome loses its display. Test new versions on a disposable profile.
- `command -v google-chrome-stable` finds the wrapper even without Chrome, so Omarchy's installer would believe it installed.

Drop the proxy once Hyprland ships the `csd` rule match ([PR #17087](https://github.com/hyprwm/Hyprland/pull/17087), merged 2026-12-08, not in 0.57.2).
Chrome 159 asks for client-side decorations on ordinary windows and server-side ones on popups (measured 2026-12-30), so the rule would be `match = { class = "google-chrome", csd = false }`, also dropping Omarchy's browser tag as its `captive-portal.lua` does.
It would float undocked DevTools too, and stops working if Chrome's "Use system title bar" is on.

## AUR packages

`[bootstrap.packages]` has two Arch prefixes, and neither stands in for the other: `pacman:<pkg>` is a sync-repo package, checked with `pacman -Q`, and `aur:<pkg>` is an AUR one, checked with `pacman -Qm` and built by `yay -S --aur --noconfirm` (`paru` when yay is absent).
AUR packages are `aur:` entries in `mise/conf.d/omarchy.toml##distro.omarchy`, shipped like any other package ([ADR-0102](adr/0102-aur-packages-mise-backend.md)).
The backend supports no pins and no `state = "absent"`, and mise never removes an AUR package, so a removal is `pacman -R` by hand; `--noconfirm` means the PKGBUILD is never shown, so review a new or upgraded AUR package yourself.
`yay` and `base-devel` are the operator's: mise installs neither, and `bootstrap.d/00_dependencies.sh` fails the run when a config declares `aur:` and one is missing.
When a sync repo ships the same name, the `aur:` entry reports it missing and `apply` replaces the repo build with the AUR one.

## Audio and Bluetooth device names

Verified 2026-12-04 against `omarchy 4.5.0-3` (shell plugins `panels/audio`, `panels/bluetooth`).
BlueZ keeps the alias in root-owned `/var/lib/bluetooth/<adapter>/<MAC>/info`; `busctl set-property ... org.bluez.Device1 Alias s <name>` sets it without root, and the PipeWire sink's `node.description` follows it.
The audio panel labels a node by `node.nick`, then `node.description`, and picks its glyph by keyword over the node's name, description and `device.icon-name`: "headphone", "headset" or "earbud" gives headphones, "bluetooth" the Bluetooth glyph, "hdmi" or "display" a monitor, anything else a speaker.
A Bluetooth sink carries no `device.icon-name` or nick, so every one shows the speaker glyph until a WirePlumber rule sets `node.nick`.
`wireplumber/wireplumber.conf.d/audio-sink-names.conf` does that, one rule per MAC in `monitor.bluez.rules` plus one for the built-in speaker in `monitor.alsa.rules`; it is machine-local and untracked.
A speaker that advertises "Audio Source" also gets a `bluez_input.<MAC>` source, a `bluez5.loopback` node PipeWire creates itself, so no WirePlumber rule renames it and the panel lists it under its alias.

## Automatic brightness (wluma)

`bootstrap.d/omarchy##distro.omarchy/wluma.sh` enables wluma's packaged user unit, but only where the package is installed (a machine with an ambient light sensor, `/sys/bus/iio/devices/*/in_illuminance_raw`) and `wluma` is on `PATH`.
The package itself is a `pacman:`/`aur:` declaration, not a `yay` call in this step ([ADR-0102](adr/0102-aur-packages-mise-backend.md)).

The tracked `wluma/config.toml` does one thing: it excludes the laptop keyboard backlight (`[[keyboard]]` with `enabled = false`), which leaves `omarchy-brightness-keyboard` the only writer of that LED ([ADR-0085](adr/0085-mx-keys-backlight-out-of-scope.md)) and keeps wluma's own idle stage from switching it off.
That stage exists: 5.x runs idle detection over `ext-idle-notify-v1` and dims displays after two minutes, independently of the shell's timers (`BACKLOG.md`, idle dimming during video).
Everything else is discovered: the ambient light sensor and the `eDP-1` backlight.
It starts from a guess and learns from manual brightness changes, stored under `~/.local/share/wluma/`.
It darkens bright pictures in games as in any window, and 5.0.4 has no setting for exceptions, so `hypr/windows.lua` pauses it while a window with Omarchy's `game` tag is fullscreen and focused; a pause made by hand stays.
Worms W.M.D gets that tag from a rule of its own there: Omarchy finds native Steam games by process, and Hyprland 0.57.2 can report the previous process for a reopened X11 window.
It writes the backlight directly and leaves hyprsunset to Hyprland's own API, so those two coexist.
The bar shows a wluma toggle as an indicator, `omarchy/indicators/Wluma.qml`: it is active while wluma adjusts and hidden until the indicator peek while it is paused, and a click or Super + Alt + Brightness Up runs `wluma toggle --all`, which lasts until the daemon restarts.
It pauses rather than stops the unit because a stop shortly after a start hangs for seconds (5.0.4 logged a panic on one), and a paused wluma neither adjusts nor learns; the indicator follows `wluma watch --json`.
The stock indicators widget loads only plain names from its own folder, so `wluma.sh` links the file into `/usr/share/omarchy/shell/plugins/bar/indicators/` and `omarchy/shell.json` lists it as `Wluma`.
Until 4.6 the entry climbed out of that folder with `../`; 4.6 rejects such names without logging anything, and the icon was gone unnoticed (found 2026-12-28).
The link is the accepted exception to [ADR-0082](adr/0082-omarchy-bugfix-added-files.md)'s rule against unowned files under `/usr`: only an Omarchy `Wluma.qml` could collide, and an update refused over it is cured by removing the link.
Naming one indicator means listing all of them, so a stock one Omarchy adds later stays hidden until it is added there; `maintenance` reports a change to the widget.

Upstream threads that would retire the link:

- [#8177](https://github.com/omacom/omarchy/issues/8177): let plugins add indicators to the hover group, the change wanted here; no maintainer reply as of 2026-12-28.
  The shape that fits is a plugin kind `indicator`, enabled like any plugin and loaded after the stock ones through the plugin bar API.
- [#16096](https://github.com/omacom/omarchy/issues/16096): extension points for first-party plugins in general, a user indicator folder among them.
- [#19038](https://github.com/omacom/omarchy/issues/19038): why the widget is not cloned instead; a clone loses night light, do not disturb, stay awake and the remote session warning.
- A standalone bar widget was tried and dropped: it cannot hide until hover, and [#18524](https://github.com/omacom/omarchy/pull/18524) removed the flag that let some imitate it.
Follow its decisions with `journalctl --user -fu wluma`; for per-decision output stop the unit and run `RUST_LOG=debug wluma`.

## Power profiles

Omarchy remembers one profile per power source under `~/.local/state/omarchy/powerprofiles/{ac,battery}` and applies it on a plug change; the battery default is `balanced` and Super + Alt + P cycles the current source's profile.
Measurements and the battery choice are in [power.md](power.md).

## Folio, gestures and workspace animation

Folio is the file manager: Omarchy's `inode/directory` default, and `SUPER + E` calls `omarchy files`.
It replaced Flea on 2026-12-23, when the `default-filemanager` bugfix step was dropped (both packages register `org.freedesktop.FileManager1`, and dbus-broker kept whichever came first).
Touchpad gestures live in `hypr/input.lua` with `omarchy_default_gestures = false` in `hypr/hyprland.lua`: three fingers sideways switch workspace, down drags the terminal pad from `hypr/pads.lua` in and up drags it out; four fingers move the window or go full screen, as in Omarchy.
`hypr/looknfeel.lua` turns workspace animation back on, a fast slide; Omarchy ships it off.

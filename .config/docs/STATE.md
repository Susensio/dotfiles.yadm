# State

## Bluetooth panel latching off after resume (2026-12-11, local quickshell build; resume test pending)

The bar showed Bluetooth off (slashed glyph, dead switch, no discovery) while BlueZ reported `Powered: yes` and the Speaker stayed connected: Quickshell's `BluetoothAdapter.enabled` cache latched `false` from the `InterfacesAdded` snapshot taken while the adapter was re-added on resume (`PowerState: Enabling`), missed the completing `Powered=true`, and nothing ever re-reads it ([omarchy#7573](https://github.com/omacom/omarchy/issues/7573); upstream fix [quickshell#1156](https://github.com/quickshell-mirror/quickshell/pull/1156)).
4.6.1 does not fix it — omarchy-pkgs master is still pkgrel 16 without the resync patch — so `quickshell 0.3.2.r7.g2b4501a-17` was built from [omarchy-pkgs#5098](https://github.com/omacom/omarchy-pkgs/pull/5098) (`028fadc`) and installed on `dell`; after `omarchy restart shell` the bar showed the connected state.
The build steps, rebuild trigger and drop condition are in [`omarchy.md`](omarchy.md) (Patching Omarchy bugs); no bootstrap step rebuilds it, and neither a fresh machine nor `nuc` has it.

Still open:
- Observe the next suspend/resume with the same shell PID: icon on, panel switch checked, discovery working.
  A regression there means the `GetAll` reply raced the transition on this controller (the delayed re-read sketched in #7573), not that the wrong patch was adopted; `omarchy restart shell` remains the stopgap.
- Drop the local build when omarchy-pkgs ships pkgrel 17+ carrying `bluetooth-adapter-resync.patch` (check the master PKGBUILD: merged is not shipped), then reinstall the repo package to be stock again, since `-Syu` sees an official pkgrel 17 as equal to the local one.
- Rebuild after a Qt ABI update rejects the local binary (the PR author hit this under Qt 6.12) or when the repo quickshell recipe moves past this pin: take the then-current recipe, keep the one-line patch, and follow the steps in `omarchy.md`.

## Omarchy 4.6 upgrade (2026-12-08, waiting; recheck around 2026-12-14)

Staying on `4.5.0-3` and not running `omarchy update`, because 4.6.0 (2026-12-05) replaces the boot splash and login screen and drew early boot and login reports.

Recheck:
- Any release after v4.6.0, and the autologin keyring bugs [#22063](https://github.com/omacom/omarchy/issues/22063) and [#22037](https://github.com/omacom/omarchy/issues/22037).
- Re-run the bugfix patch dry-run against the target tag (`~/Projects/omarchy` has `v4.6.0`).

Before updating:
- Commit pending work (the user finishes the GTK palette first), so migration edits show in `yadm diff`.
- Drop `wheel-scroll`'s menu patch (it still applies, beside upstream's own wheel handler; check the emoji half), `battery-warning-discharging`, `uwsm-mise-shims` and the mimeapps half of `default-editor-mime`; 4.5 still needs them until then.
- Decide on the new default touchpad gestures (`omarchy_default_gestures = false` turns them off).

During and after:
- Do not reboot if migration `1795834060` says a boot image was not rebuilt.
- `power-discharging` and `browser-critical-timeout` no longer apply to 4.6.0: check whether the bugs remain, then rebase or drop.
- Check `hypr/monitors.lua` after its rewrite; trial the new display panel with hyprmoncfg disabled (would supersede [ADR-0142](adr/0142-keep-hyprmoncfg-over-station.md)).
- Try Folio; its Open and Save dialogs revert with `FileChooser=gtk` in `xdg-desktop-portal/hyprland-portals.conf`.
- Automatic account rotation is gone ([#19743](https://github.com/omacom/omarchy/pull/19743)), so the agent accounts goal below shrinks to two accounts with a threshold notification.
- Revisit [`plans/tpm2-luks.md`](plans/tpm2-luks.md): it assumes Plymouth, and TPM2+PIN unlock landed upstream after 4.6.0 ([#21887](https://github.com/omacom/omarchy/pull/21887)).

## Superwhisper's native dictation shortcut (2026-12-05, awaiting support)

`Ctrl + Alt + Space` stays bound because Superwhisper refuses to save without a recording shortcut of its own (`Keep at least one recording shortcut`, unchanged in 1.4.1), and Omarchy's installer and migration `1793477875` set that chord for it.
The invariant, the inert `shortcuts pause on` and the bind description the settings window matches are in [`docs/omarchy.md`](omarchy.md) (Dictation).

Still open:
- Send the draft in `.scratch/superwhisper-report-short.md` (long form beside it) to support@superwhisper.com; email is the only tracker, since `superultrainc/superwhisper-linux-releases` disables issues. Ask the zero-shortcut half on [superwhisper.userjot.com](https://superwhisper.userjot.com), which answers scripted requests with 500, so its duplicates are unchecked.
- If support declines, choose between an unused chord (`Ctrl+Alt+F24`, reset by the next Omarchy install or migration) and keeping `Ctrl + Alt + Space`; a watcher unbinding after each reload races the reapply, which lands within 100 ms.
- Drop this section and the drafts once the chord is gone or accepted.

## remote-pi paused (2026-12-02)

Disabled in `pi/agent/settings.json` (`extensions: []`, `skills: []`) because it prompts on every new session; no phone was ever paired.
To resume: restore the plain `"npm:remote-pi"` entry, run `/remote-pi`, scan the QR code with the Remote Pi app, and decide between the community relay and a self-hosted one on `nuc` (`relay/` in the repo; the community relay sees routed plaintext).
Phone prompts cannot approve desktop permission asks ([ADR-0130](adr/0130-remote-pi-phone-permissions.md)); `REMOTE_PI_HOME` is [remote_pi#359](https://github.com/jacobaraujo7/remote_pi/issues/359).

## Omarchy agent accounts on an XDG Claude home (2026-11-30, PR pending upstream)

Goal: two Claude subscriptions in the Omarchy agents icon, with rotation near a limit.
It cannot work on `omarchy 4.5.0-3` here, because `CLAUDE_CONFIG_DIR` points at `~/.config/claude`; the measured model is in [`docs/omarchy.md`](omarchy.md) (Agent accounts).

- Upstream: [issue #20911](https://github.com/omacom/omarchy/issues/20911), fixed by [PR #20914](https://github.com/omacom/omarchy/pull/20914) (branch `agent-account-primary-home` on `Susensio/omarchy`, worktree `~/Projects/omarchy-wt-primary-home`, new test `agent-account-primary-home-test.sh`).
- No local bugfix step yet, deliberately: the PR is written against `quattro`, which seats the chosen Claude login into the primary home, and 4.5.0-3 does not (the `claude` wrapper there skips the account choice whenever `CLAUDE_CONFIG_DIR` is set).
  Its diff does not apply to the installed files, so an [ADR-0057](adr/0057-omarchy-bugfix-patch-steps.md) step has nothing to carry.
  A `v4.6.0-rc1` tag exists, but `pacman -Si omarchy` still offers 4.5.0-3 (checked 2026-11-30).

Still open:
- When a package carrying the fix ships (or #20914 merges and a release follows), run `omarchy agent account add claude <name>` for the second login (today only in ai-usagebar's `accounts/second`); Omarchy's registry still reads its "Main" at `~/.claude`, so it shows signed out; then `omarchy agent account list claude` should show both, and `omarchy agent account mode claude auto <threshold>` turns rotation on.
- `~/.claude` was removed on 2026-11-30 (its login moved to ai-usagebar's `accounts/second`); Claude Code itself recreates `~/.claude/{ssh,bridge-spawn}` (hardcoded in 2.1.322), which the user tmpfiles file removes at login (`environment-architecture.md` §6). Not filed upstream: Claude Code, Hermes Desktop. `remote-pi`'s half-honoured `REMOTE_PI_HOME` is [remote_pi#359](https://github.com/jacobaraujo7/remote_pi/issues/359).
- The second login was moved out of `~/.claude` by hand on 2026-11-30 (the permission policy blocks `.credentials.json` paths for agents), to `~/.config/ai-usagebar/accounts/second/`; it was signed in at `~/.claude` because Omarchy's first sign-in runs with `CLAUDE_CONFIG_DIR` unset.
- If the PR is rejected or stalls past the release, rebase it as a step against the shipped files instead of waiting.
- Delete the worktree and branch once #20914 merges: `git -C ~/Projects/omarchy worktree remove ~/Projects/omarchy-wt-primary-home`.
- Until then, `omarchy.agents` shows the `~/.config/claude` login's limits (its usage collector follows `CLAUDE_CONFIG_DIR`; verified 2026-11-30, same numbers as ai-usagebar's `main`) and cannot show the second, while `ai-usagebar/config.toml` (untracked, mode 600) names both logins as `[[anthropic.accounts]]` (`main` = `~/.config/claude`, `second` = `~/.config/ai-usagebar/accounts/second`, ai-usagebar's own XDG layout, so nothing lives in `~/.claude`; sign it in with `CLAUDE_CONFIG_DIR=~/.config/ai-usagebar/accounts/second claude auth login`) so the bar shows both quotas; drop the `second` entry when that login is re-added as a named Omarchy account.

## Speaker calibrator plugin: two crackles (2026-11-22, patch pending upstream)

Two separate crackles with separate causes, both on `dell`.

- **Random, under load:** realtime scheduling was missing. The plugin's filter-chain unit asks RTKit to make its data thread realtime, but nothing installs `rtkit` on x86_64 Omarchy (upstream adds it only for aarch64). Installed and enabled here; the plugin's DSP thread and PipeWire's ALSA thread both run `SCHED_RR 20`. Upstream, [issue #40](https://github.com/thefreshoffice/omarchy-speaker-calibrator/issues/40) asks for it in the dependency table and the panel's package check.
- **On every volume change:** the loudness tracker forked a `pw-cli` and connected a client per ramp step, 7–16 per key press. [PR #42](https://github.com/thefreshoffice/omarchy-speaker-calibrator/pull/42) streams the ramp through one session; verified here (a 12-step ramp lands on its target, ~100 ms warm, eight writes 135 ms forked against 1 ms). [issue #41](https://github.com/thefreshoffice/omarchy-speaker-calibrator/issues/41) carries the report, corrected to withdraw its measured claims after the capture path proved unreliable (`omarchy_speaker_tuning.monitor` taps the filter's input, not its output).

The plugin clone's `origin` is `Susensio/omarchy-speaker-calibrator` and `upstream` is `thefreshoffice/omarchy-speaker-calibrator`, with `origin/main` holding the fix commit, so `omarchy plugin update thefreshoffice.speaker-calibrator` reports "up to date" instead of failing ([ADR-0122](adr/0122-plugin-patch-on-fork.md)); `plugins.conf` and the shell placement are untouched.

Still open:
- Once #42 merges, reset the fork and delete it: `git -C ~/.config/omarchy/plugins/thefreshoffice.speaker-calibrator fetch upstream && git reset --hard upstream/main && git push --force origin main`.
- `rtkit` is in no bootstrap step, and the plugin's dependency table omits it, so a rebuilt machine loses realtime scheduling and the random crackle returns. `dependencies.txt` entries are `command [package]`, so the candidate is `rtkit-daemon rtkit` (the same package name on pacman and apt). Held back until #40 decides whether the plugin should offer it itself.
- Neither fix has been through a fresh-machine bootstrap; both are verified on `dell` only.

## Secrets: the pass vault (2026-11-18, migration complete on `dell` and `nuc`)

The flow and its decisions are in [`docs/secrets.md`](secrets.md) and ADR-0115; what remains is leftovers.

- Left on nuc: the fossil autostash of the moot link rewrite (`yadm stash drop`), and a logout/login for `environment.d`.

## pi-permission-system cd home-prefix patch (2026-10-24)

The patch library carries `pi-permission-cd-home-prefix`, the `~` / `~/…` cd-target fold, because 41.0.0 resolves a relative token after such a `cd` against the session cwd and asks about a path that does not exist.
[ADR-0101](adr/0101-cd-home-prefix-patch.md) holds the reasoning and the drop condition; [gotgenes/pi-packages#1083](https://github.com/gotgenes/pi-packages/issues/1083) and [PR #1084](https://github.com/gotgenes/pi-packages/pull/1084) carry the upstream change.
PR #1084 was still open on 2026-12-08 and 46.1.1 is installed with the patch applied; finish it by deleting `pi/agent/patches/pi-permission-cd-home-prefix/` once a release contains the fix, then `pi update --extensions`; do not adapt the patch if the upstream shape differs.
The patch only takes effect after a `/reload` or restart, since the bundle is built from it.

## Omarchy gruvbox and Helix upstream handoff (2026-09-30)

The roadmap, completed upstream work and local-experiment constraints are in [`docs/plans/gruvbox-upstream.md`](plans/gruvbox-upstream.md); this section holds only live state.

- Open upstream: [PR #13843](https://github.com/omacom/omarchy/pull/13843) (Helix theme provisioning) and Suggestions Discussion [#13864](https://github.com/omacom/omarchy/discussions/13864) (gruvbox naming), waiting on maintainer answers; #6696 (Helix template) was open at the time of its review comment — check before proposing template edits.
- The local override `omarchy/themed/helix.toml.tpl` is live (vivid syntax roles, transparent background) and must be revised or removed by explicit choice after the merged fallback is tested.
- Live selections: Helix uses `omarchy`, Herdr uses vendor `gruvbox`.
- Standing constraint: do not swap the classic gruvbox palette tiers or submit the vivid variant wholesale; the vivid scratch themes were tried and deleted on 2026-10-03.

## Omarchy migration

Setup and the standing oddities are in `docs/omarchy.md`; `~/Projects/omarchy` is the upstream checkout.

### Observe live (open since 2026-09-29 to 10-05)

- Observe the next live theme switch in Foot inside tmux (ADR-0075): pane and status colours, no intermediate flash on inactive panes, the cursor colour after an app sends OSC 112, and `tmux show-environment -g COLORFGBG` plus a new pane's environment.
  If a pane's ANSI palette or a redraw turns out to matter, the dropped pane-TTY OSC writes and `SIGWINCH`/`refresh-client` are the first candidates to restore into the hook.
- ADR-0069: observe menu Suspend on battery hibernating after 5h, the lid on AC staying suspended, and an unplug during sleep starting the countdown.
- `fingerprint.sh` has not run on a fresh machine; Dell's driver crashed fprintd once at enroll stage 9 of 12, then enrolled cleanly on a retry.
- ADR-0076 applied 2026-09-29: chords, the power-key cluster, the Print family, the notification and panel families, and zen mode are all live; the full inventory and its corrections live in the record (`omarchy menu keybindings --print` lists the set).
  Still to observe live: Super + Alt + hjkl's `window.move({ monitor })` (wiki-verified, unexercised), Shift + Power's suspend, Ctrl + Print's QR decode, dictation's hold/latch/latch-then-Insert, and the wifi/bluetooth toggles' state reaching the bar panels; zen mode was measured and kept 2026-10-03, and the later-adopted keys (keybindings menu, nightlight/idle toggles, last notification, cursor zoom) load clean but are unexercised from the keyboard.

### Bugfix steps waiting on upstream

Each is an ADR-0057 step under `yadm/bootstrap.d/omarchy/bugfix/`; delete it once its PR ships.

- `uwsm-mise-shims.sh`: [#13364](https://github.com/omacom/omarchy/pull/13364) drops `10-omarchy`'s `mise activate bash --shims`, which put the shims ahead of `environment.d`'s `PATH`.
  #13364 was closed 2026-11-23 as superseded by [#19891](https://github.com/omacom/omarchy/pull/19891), which replaces the line with a fork-free prepend that dedupes instead; keep the step until the packaged file carries that block (the patch then stops applying).
- `hypr-envs-path.sh`: [#13351](https://github.com/omacom/omarchy/pull/13351) drops the `PATH` prepend from `default/hypr/envs.lua`.
- `keybindings-menu-submaps.sh` was dropped after 4.5: with no submap bindings left (ADR-0076) it patched a menu that had nothing to group, and the patch no longer applies.
- `keyboard-backlight-hibernate.sh` was dropped on 2026-11-23: the installed hook already calls `omarchy-brightness-keyboard off` before hibernating and `restore` after resume, so the patch no longer applies (checked against `omarchy 4.5.0-3`).
  Observe the next suspend-then-hibernate resume.
- `nightlight-schedule-refresh.sh`: [#13684](https://github.com/omacom/omarchy/pull/13684) (worktree `~/Projects/omarchy-nightlight`) re-probes hyprsunset a second past every minute, so the 07:00/20:00 switches reach the bar ([issue #8286](https://github.com/omacom/omarchy/issues/8286)); `nightlight-probe-guard.patch` drops a probe that lands while a toggle is applying.
  Observe the next scheduled switches, including one crossed while suspended.
  [hyprwm/hyprsunset#95](https://github.com/hyprwm/hyprsunset/pull/95) (per-profile `on-switch`) merged 2026-10-09, but the newest release is still v0.4.0 (2026-07-13) and the installed binary has no `on-switch` flag, so the polling stays until the first release after v0.4.0 ships (checked 2026-11-11; no later tag exists yet); `on-switch = omarchy-shell -q nightlight refresh` in `hypr/hyprsunset.conf` then replaces it.
- `pi-theme-agent-dir.sh` was dropped on 2026-11-23: the packaged `omarchy-theme-set-pi` already honours `PI_CODING_AGENT_DIR` (checked against `omarchy 4.5.0-3`), so the patch no longer applies. #13693 stayed closed unmerged; #13691 is still open for the skills-link half.
- `default-editor-mime.sh`: applies [#7446](https://github.com/omacom/omarchy/pull/7446), so text files opened from a file manager follow the menu's editor; `mime.sh` points at its handler and keeps doing so after the step goes.
  A review proposing the handler in the shipped `mimeapps.list` instead is on the PR, branch `default-editor-handler-review` on the fork; refresh the patch if the PR adopts it.
- `default-filemanager.sh`: applies [#10542](https://github.com/omacom/omarchy/pull/10542), a Defaults entry for the file manager; Super + E calls its `omarchy-launch-filemanager`, so revert that binding if the PR is rejected.
  A review with three follow-up commits (launch through the desktop entry, shims for `omarchy-launch-nautilus`, leave foreign FileManager1 registrations alone) is on the PR, branch `default-filemanager-review` on the fork; refresh the step if the PR adopts them.
- `wheel-scroll.sh`: applies [#8959](https://github.com/omacom/omarchy/pull/8959), so touchpad scrolling moves the menus and the emoji picker by an eighth of the list per notch (the slowness is [issue #7361](https://github.com/omacom/omarchy/issues/7361); Hyprland's `touchpad.scroll_factor = 0.4` applies to layer surfaces and has no layer-rule override).
  Applied by a terminal `yadm bootstrap` on 2026-10-05; pending `omarchy-restart-shell`, then a real touchpad check that rows still hover and click.

## pi permission reviewer

Committed 2026-09-29, reordered 2026-10-18 ([ADR-0092](../adr/0092-pi-tier-order-by-intelligence.md)) and 2026-11-05 ([ADR-0103](../adr/0103-pi-rung-order-shared-quota.md)): the auto-reviewer calls `alias/reviewer` from `pi-model-fallback-alias` (`pi/agent/model-alias.json`).

- The `claude-bridge/claude-haiku-5-5` rung needs no patches since pi-claude-bridge 0.13.x: [#216](https://github.com/elidickinson/pi-claude-bridge/pull/216) was closed unmerged on 2026-12-01 because 0.13.0 removed prompt capture, and a reviewer run on 0.13.2 with both local patches removed allowed commands through the normal path (2026-12-08); both patch directories are deleted.
  `followUpReviews` is back at its default `auto` (2026-12-08): three reviews on the haiku rung resumed one session with 83–88% cache hits.
- Untested: whether `deepseek-v4.1-flash` and `mimo-v2.6-flash` judge risky asks as well as `codex-auto-review` does; only safe commands were exercised.

## pi model catalog

[ADR-0094](adr/0094-pi-model-catalog-bootstrap.md): `yadm/bootstrap.d/pi/models.sh` refreshes the catalog daily.

- Untested on a machine that has never run pi: the step's fresh-store path was exercised against scratch agent directories, not a real first bootstrap.

## pi model fallback

The ADRs ([0092](adr/0092-pi-tier-order-by-intelligence.md), [0093](adr/0093-pi-tier-lead-by-capability.md), [0103](adr/0103-pi-rung-order-shared-quota.md)) carry the chain orders; `pi-claude-bridge-index` carries only the #216 standalone route.

- `pi-model-fallback-alias-keep-provider` (since 2026-11-24, [ADR-0136](adr/0136-alias-keeps-target-provider.md)) keeps the answering target's provider on alias messages, so pi-claude-bridge replays their thinking and stops rewriting the Claude session on every call.
  Drop it once the alias ships a provider option; the relabel is not yet filed against the alias upstream.
  Untested: footer and usage attribution, the permission reviewer, and a mid-session failover with mixed-provider history.
- Untested live: the failover fix is covered by pi-claude-bridge's own test, not by an exhausted-quota run against a real chain.
- claude-bridge once rewrote `pi/agent/claude-bridge.json` during this work and a `yadm restore` brought back the committed file; cause unknown, watch for a repeat before blaming the patch.

## Tailscale mesh and signing keys (2026-11-10)

`dell` and `nuc` answer Tailscale SSH on their tailnet IP ([ADR-0109](adr/0109-tailscale-ssh-mesh-per-machine-signing-keys.md), [ADR-0117](adr/0117-one-key-two-slots.md); matrix in [access.md](access.md)).

- Unverified: the phone reaching `nuc` by tailnet name with no credential. Termux's `ssh` should offer "none" authentication; a phone app that demands one cannot.
- `dell` runs no sshd, so it is reachable only through Tailscale SSH, and every other machine's bootstrap has yet to run the signing step.

## yadm alt race and commit signing (2026-10-24)

`~/.ssh/id_ed25519` now exists without a passphrase and `commit.gpgsign` is on, so every commit signs unattended ([ADR-0100](adr/0100-passphraseless-signing-key.md)).
`git/allowed_signers` carries the same public key, which is what turns the local `U` (signed, unknown signer) into `G`.

- Opened [yadm PR #550](https://github.com/yadm-dev/yadm/pull/550), which restores `ln -nfs` in `ln_relative()` so two concurrent `auto-alt` runs replace the link instead of one failing; reported `verified: true` on `develop` `bbb58e6`, with [issue #549](https://github.com/yadm-dev/yadm/issues/549) as the report and a comment on [#538](https://github.com/yadm-dev/yadm/pull/538) recording that #538 fixes only the steady-state case.
- Until a yadm release carries the change, `bootstrap.d/omarchy##distro.omarchy/omarchy##distro.omarchy` regenerates whenever two yadm commands overlap; `bootstrap.d/yadm-alt-selflink.sh` removes it on every bootstrap (so after a pull or an `omarchy update`), and the link is untracked either way.
  Delete that step once PR #550 is in a release: `maintenance` reports the PR when it merges, and merged is not released, so compare `yadm version` first.
- The PR's `test_alt_concurrent` is the only new failure-free test: the 20 other failures in `test/test_alt.py` need template processors (`envtpl`, `j2cli`, `j2`, `esh`) this machine does not have, and predate the change.

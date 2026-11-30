# ADR-0137: Let `asroot --yolo` open a timed window of unprompted root, approved once, instead of approving every command

Status: Accepted
Date: 2026-11-27

## Context

ADR-0134 approves every agent root command, and dropped a shared sudo cache because, while fresh, it gave root to any `sudo` an agent hid in a script.
Bursts of agent root calls (package installs, service edits) meant typing the password into one popup after another.

## Decision

`asroot --yolo [N[s|m]|off]` (default 5m, at most 60m) opens or closes the window.

- Opening is approved through the normal `asroot` path (pkexec dialog or sudo popup), so an agent cannot grant itself the window.
- In the sudo-askpass popup of an agent's command, Ctrl+Y at any point while typing the password toggles a 5-minute window along with the command shown (the prompt line says so).
  The popup only sends `SIGUSR1` (Ctrl+Y) or `SIGUSR2` (plain answer) to `asroot`, sudo's parent (checked against `/proc`), which bash holds until sudo returns; no file, and the password goes to sudo once, as usual.
  After the command succeeds, `asroot` itself runs `sudo -n asroot-yolo-grant` on the credentials its own sudo just cached (the cache is keyed to asroot's pid), and prints the result on stderr.
  A `--yolo` call, a bare `sudo -A`, or a command that failed opens nothing; a plain answer in a later popup (sudo re-asks after a mistyped password) cancels an earlier Ctrl+Y (`SIGUSR2`).
  The polkit dialog at the desk takes no extra key, so there the window comes only from `asroot --yolo`.
- The root side is `/usr/local/sbin/asroot-yolo-grant <secs> <user>`, a root-owned copy installed by the `asroot-yolo-grant` bootstrap step, so the path the person approves cannot be edited by the user. It grants only the approving caller.
- The grant is `/etc/sudoers.d/zz-yolo` (`NOPASSWD: ALL` for the user, with `NOTAFTER` at the expiry, so sudo ends it even if the timer never ran) plus `/run/asroot-yolo` holding the expiry epoch. The grant excludes `asroot-yolo-grant` from `NOPASSWD`, so an agent inside the window cannot renew it without approval, and the helper serialises open and close with a lock.
  A transient root timer, `asroot-yolo`, removes both; it starts before the grant is written, and a failure removes the grant. `--yolo` again restarts it and `off` closes it at once.
- While the flag is unexpired, `asroot <cmd>` runs `sudo -n <cmd>` without a prompt.
- A tmpfiles entry (`r!`, installed by the Omarchy `agent-sudo` bootstrap step) also removes a leftover grant at boot; `NOTAFTER` covers hosts without it.

## Consequences

For the window, ADR-0134's per-command approval is suspended: any `sudo` the user's processes run gets root, including one hidden in a script, and Pi's positional `sudo *` deny and the reviewer are the only remaining guards against bare `sudo`.
The window is opt-in and bounded, which is the difference from the shared cache ADR-0134 rejected.
The window is also open to processes that are not agents, by the same user.
With Ctrl+Y one password approves both the command shown and the window; the popup's prompt line says so while it is on.
The window opens when the approved command ends, so only later calls skip the prompt, and a long command does not spend the window.
Accepted limits: any approved `asroot` command's cached credentials (ADR-0134's shared parent process) also let a script in the same command run `sudo -n asroot-yolo-grant 3600 <user>`, turning one approval into a window; the guards are Pi's `sudo *` deny and the reviewer. During the window any process of the user can run `sudo -n asroot-yolo-grant 3600 <user>` to extend it, and any process of the user that can type into the popup (`tmux send-keys`, the herdr socket) can send Ctrl+Y while the person types, in which case only the red prompt line shows it.
A mistyped password costs one failed login, as without Ctrl+Y: an earlier design replayed the password to a second `sudo`, which counted twice against `pam_faillock` (Arch's `system-auth`, deny=3).

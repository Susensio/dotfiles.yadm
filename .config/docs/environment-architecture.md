# Linux Environment Variable Architecture (The "Mess" Explained)

This document explains how environment variables move between systemd, the Mint Cinnamon session, and Fish, with the Omarchy uwsm path described separately.
It also details the XDG setup and the relevant boot sequences.

**Historical Context:** This architecture was born during the transition period where Linux desktops moved background services to `systemd --user`, but the UI session remained managed by X11/LightDM.
These two worlds do not naturally share an environment, leading to "stale" variables in terminals and background services.
This setup bridges that gap.

Sections 1–6 describe Mint's X11/LightDM setup.
Section 8 describes the Omarchy Wayland/uwsm setup.

## 1. The Core Problem: Two Hierarchies
On a modern Linux desktop, there isn't a single "root" process for everything.
At login, the system splits into two independent branches:

### Simplified Process Tree
```text
systemd (PID 1)
├── lightdm (Display Manager)
│   └── lightdm --session-child
│       └── cinnamon-session
│           ├── cinnamon (Window Manager)
│           └── [Graphical Apps] (e.g., Chrome)
└── systemd --user
    ├── dbus-daemon (Session Bus)
    ├── gnome-terminal-server
    │   └── fish (Your Shell)
    └── [Background Services] (Pipewire, GVFS, Portals)
```

Because these two branches are independent, a variable set in one (e.g., via `lightdm`) is **not** automatically visible to the other (e.g., a service started by `systemd --user`).

## 2. The X11 Boot & Sourcing Sequence
Understanding *when* files are sourced is critical to avoiding race conditions.

### Phase 1: The PAM/Systemd Layer (The Foundation)
1.  **PAM Login:** When you enter your password, `pam_systemd` starts the `systemd --user` manager.
2.  **Environment Generators:** `systemd --user` immediately runs generators, including `systemd-environment-d-generator`.
    *   **Static base:** `~/.config/environment.d/*.conf` are loaded now.
    *   **XDG Foundation:** `10_xdg.conf` sets up the base paths.

### Phase 2: The LightDM Layer (The UI Branch)
1.  **`lightdm-session`:** Starts and sources global and user profiles:
    *   Sourced: `/etc/profile`
    *   Sourced: `~/.config/profile` (Redirected via our XDG bootstrap)
2.  **Xsession scripts:** The same Bash wrapper sources `/etc/X11/Xsession.d/` in filename order:
    *   **Step A: The Pull (`00xdg-compliance` -> `40x11-common_xsessionrc`):**
        *   `00xdg-compliance` redirects `USERXSESSIONRC` to `~/.config/X11/xsessionrc`.
        *   **Action:** `xsessionrc` runs `source <(systemctl --user show-environment)` to pull the systemd variables into the X session, filtering out shell-managed names first (`PWD`, `USER`, `HOME`, `SHELL`, `SHLVL`, `_`) since this process `exec`s onward into `cinnamon-session` — see [ADR-0043](adr/0043-drop-display-guard-filter-env-import.md).
    *   **Step B: The Push (`95dbus_update-activation-env`):**
        *   **Action:** Runs `dbus-update-activation-environment --systemd --all`.
            This pushes the X11 environment (containing `DISPLAY`, `XAUTHORITY`, etc.) back into `systemd --user`.
    *   **Step C: The Unpin (`96fix-env-precedence`):**
        *   **Action:** Calls `systemctl --user unset-environment` for the names `environment.d`'s generator owns.
            This clears the dynamic overrides from Step B once at X11 session startup, so later `environment.d` reloads can take effect — see [ADR-0050](adr/0050-unpin-x11-at-session-start.md).
            `DISPLAY` and `XAUTHORITY` are not generator-owned, so they are deliberately left pinned, not unset.

### Phase 3: The Shell Layer (The Interactive Experience)
1.  **Terminal Startup:** You open a terminal.
    `gnome-terminal-server` (child of systemd) spawns a shell.
2.  **The Fish Transition:** `~/.config/bash/bashrc` detects a plain interactive session and `exec fish`, passing `--login` when bash was itself a login shell.
3.  **The Final Sync:** `01_environment.fish` detects an interactive (or login) shell and calls `_env_pull`.
    *   **Action:** Fetches the current environment from `systemd --user`, including session overrides.

## 3. The Static Base: `environment.d`
We use `systemd-environment-d-generator(8)` to maintain the static configuration shared by user services.
Session managers can override individual names in the same user manager.
*   **Location:** `~/.config/environment.d/*.conf`
*   **The Foundation (`10_xdg.conf`):** This is the cornerstone of our XDG compliance.
    It:
    1.  Defines the standard XDG base directories (`XDG_CONFIG_HOME`, `XDG_CACHE_HOME`, etc.).
    2.  Forces many standard tools (Rust, Node, Python, GnuPG, GTK) to use these directories instead of their default dotfiles in `$HOME`.
*   **Excluded from every import:** `systemctl --user show-environment` also reports shell-managed names that must never be imported verbatim: `PWD`, `USER`, `HOME`, `SHELL`, `SHLVL`, `_`.
    Importing `PWD` would desynchronise it from the real working directory; `SHLVL` is the shell's own count of its nesting depth.
    Every consumer of `show-environment` filters these six names out before importing: `fish/functions/environment/_env_fetch.fish`'s `readonly_vars` list, and an inline `grep -Ev '^(PWD|USER|HOME|SHELL|SHLVL|_)='` in both `~/.config/profile` and `~/.config/X11/xsessionrc`.
    See [ADR-0043](adr/0043-drop-display-guard-filter-env-import.md) for why each of the three keeps its own copy instead of sharing one.

## 4. Why `_env_pull` and Fresh Shells are Mandatory
A new terminal inherits its environment from whatever launched it, and that launcher's environment was fixed when the session started.
On Mint that is `gnome-terminal-server`, activated once by Cinnamon; on Omarchy it is Hyprland, started once by uwsm; a multiplexer adds a second layer (a tmux or herdr server older than the last `environment.d` change).
* **The Consequence:** If you update your environment (e.g., via `env_reload`), the launcher does **not** see these changes.
  Every new terminal would inherit its *stale* environment.
* **The Solution:** Fish's `conf.d` pulls the `systemd --user` environment at the start of every interactive shell (and of every login shell, even non-interactive — see [ADR-0003](adr/0003-shell-entry-bash-then-fish.md)'s amendment), bypassing the stale process tree.
* **The Limit:** Only shells get this.
  Anything else Hyprland or Cinnamon launches (apps, launchers, menus) keeps the session-start environment until the next login.

### 4a. What a Pull Overwrites: the `PATH` Edge
`_env_pull` does `set -gx` for every name the manager reports, and the manager exports `PATH`, so an interactive (or login) fish — or `env_reload` in the current one — replaces the shell's `PATH` wholesale with the manager's.
Per-shell `PATH` edits are therefore ephemeral here:

* **Dropped:** a venv's `bin/` prepend, a direnv-style prepend, any ad-hoc `PATH=...` export inherited into the nested shell.
* **Kept:** variables the manager does not define, such as `VIRTUAL_ENV` — a venv keeps its markers but loses its interpreter from `PATH`, which is a stale activation, not a clean exit.
* **Unaffected:** `PATH=whatever ./script` and every `fish -c` command; `fish -c` never pulls (ADR-0003 amendment), so one-shot and script entrypoints keep their export. Only nesting into an interactive shell can drop it.

Durable `PATH` changes belong in `environment.d` (then `env_reload`); for an ephemeral one that must survive a nested interactive shell, `fish -C 'set -gx PATH /my/venv/bin $PATH'` re-prepends after the pull (`conf.d` runs before `-C`), or re-activate the venv (`source .venv/bin/activate.fish`) after the nested shell starts.

## 5. Shell Lifecycle & Transitions

### The Bash-to-Fish Relay
While Fish is our primary interactive shell, we use Bash as the entry point for compatibility:
1.  **Entry:** Most sessions start `/bin/bash`.
2.  **Relay (`~/.config/bash/bashrc`):** If the shell is interactive and runs no command string (`bash -ilc` stays in bash), it `exec`s into `fish`, unless its parent is `fish`, `bash`, `sh` or `zsh`, so that `bash` typed in a shell stays bash.
    The parent's name decides, not `SHLVL`: every script in a launch chain raises it, so a terminal opened from such an app (Folio started by Steam's `xdg-open`) stayed in bash.
    The cost: an interactive bash opened by a non-shell program, such as an editor's terminal or a named script, switches to `fish`.
    `yadm/bootstrap.d/20_fish.sh` keeps the relay at the top of `bashrc`, rewriting it when it changes.
3.  **State Preservation:** Bash checks if it is a login shell and passes the `--login` flag to Fish, keeping the POSIX login contract; fish's env sync no longer depends on it ([ADR-0003](adr/0003-shell-entry-bash-then-fish.md) amendment).

### Login Shell Support (`~/.config/profile`)
This architecture works seamlessly on TTYs, for SSH login shells, and for any other login shell (SSH commands are covered below):
1.  **Login:** `/bin/bash` starts as a login shell and sources `~/.config/profile`, which sources `bashrc` first.
2.  **Interactive Transition:** If interactive, `bashrc` `exec`s into `fish` here, replacing the process before it ever reaches step 3 below.
3.  **Systemd Sync:** Otherwise (a non-interactive login shell, e.g. `bash -lc '...'`, or an interactive shell whose parent is a shell), control returns to `profile`, which unconditionally pulls the latest environment from `systemctl --user show-environment`, filtering out shell-managed names first.
    Before [ADR-0043](adr/0043-drop-display-guard-filter-env-import.md) this step only ran when no graphical display was detected, leaving a non-interactive login shell in a graphical session unable to reconstruct its own `$PATH` — the gap that ADR closes.

### SSH Commands
The relay and `profile` cover login shells only.
`ssh host cmd` over Tailscale SSH skips PAM and runs `bash -c cmd`: not login, not interactive, with a bare environment.
`/etc/bash.bashrc` is the only file bash reads there, and stock Debian returns from it at the `PS1` guard.
The bootstrap therefore puts one line above that guard that sources `profile` when `PS1` is unset and `SSH_CLIENT` is set ([ADR-0133](adr/0133-ssh-commands-login-environment.md)).
A server launched by an SSH command (herdr's remote server, `ssh -t host tmux`) keeps that environment, and its non-shell children (herdr popups, tmux `run-shell` and `#()`) inherit it instead of pulling.
Interactive fish panes pull for themselves, so only those children depend on the line.

## 6. XDG Compliance & Dotfile Management
Our system is designed to keep `$HOME` clean by adhering strictly to the **XDG Base Directory Specification**.

### The Bootstrap (`yadm/bootstrap.d/10_xdg_compliance/`)
These scripts perform the initial "surgical" moves and configuration:
*   **Bash:** Config is moved to `~/.config/bash/` and patched via `/etc/bash.bashrc`.
*   **Profile:** Moved to `~/.config/profile` and sourced via `/etc/profile.d/`.
*   **X11:** `xsessionrc` is moved to `~/.config/X11/xsessionrc`.
*   **XAuthority:** Moved to `/var/run/lightdm/` (via `lightdm.conf`) to avoid `.Xauthority` in `$HOME`.
*   **Sudo:** Disables the `~/.sudo_as_admin_successful` flag.

### Tools that ignore XDG
*   **wget:** `WGETRC` points at `wget/wgetrc`, whose `hsts-file` moves `~/.wget-hsts` to `~/.local/share/wget-hsts`.
*   **adb:** reads only `$HOME/.android`, whatever `ANDROID_USER_HOME` says, so `~/bin/adb` runs it with `HOME=$ANDROID_USER_HOME`.
*   **XCompose:** nothing types compose sequences since Caps stopped being Multi_key, so Omarchy's `fcitx5.sh` step deletes the installer's `~/.XCompose`.

### Hidden entries in `$HOME`
`xdg-ninja` (a mise tool) lists what it recognises; the rest is traced by hand to whoever hardcodes the path.
Where a variable exists it goes in `environment.d/10_xdg.conf` (`DOCKER_CONFIG`, `RUFF_CACHE_DIR`, `clasp_config_auth`, `TUF_ROOT`); clasp's `--help` says its variable takes a folder, but only a file path works.
What no variable reaches, and why:
*   **Required or intentional:** `.ssh`, `.github` (the README clone), `.git-crypt` (git-crypt's key store, tracked because yadm's worktree is `$HOME`).
*   **Hardcoded by the app, and kept:** `.pki` (NSS; Chromium recreates it), `.cua-driver` (the vendor installer's prefix, installed by Hermes' computer-use backend; its config follows `XDG_CONFIG_HOME`), `.pi/remote` (the `remote-pi` extension joins `os.homedir()`, and its `REMOTE_PI_HOME` is honoured by only some modules, so it splits state; [remote_pi#359](https://github.com/jacobaraujo7/remote_pi/issues/359)).
*   **Hardcoded by the app, and removed at login:** `~/.claude/{ssh,bridge-spawn}` (Claude Code ignores `CLAUDE_CONFIG_DIR` for both) and `~/.hermes/desktop-ssh` (Hermes Desktop's `REMOTE_LOCK_DIR` ignores `HERMES_HOME`).
    `user-tmpfiles.d/home-leftovers.conf` removes them with `r` lines, which only ever delete an empty directory, and `bootstrap.d/home-tmpfiles.sh` enables the user unit that applies it at login.
    Login-only is deliberate: the dirs return during a session (Claude Code writes `~/.claude/ssh` while a session runs, observed 2026-11-30), a watcher was declined.
    Hermes' `computer-use install` pollutes other harnesses at the same time (skill links in every harness root); the skills step rehomes or drops them.
Skill links an installer writes into `$HOME` roots (Omarchy's, Superwhisper's, cua-driver's) are the skills step's job ([ADR-0068](adr/0068-xdg-agent-skill-roots.md)): add a vendor to its table.

### Known Exception: `~/.xsession-errors`
Unfixable in userspace: LightDM writes it internally, compiled into the daemon (`strings /usr/sbin/lightdm` shows the literal path), before our `session-wrapper` (`/usr/sbin/lightdm-session`, not `/etc/X11/Xsession`) even runs.
No env var, patch, or symlink reaches it.
Longstanding upstream request, unaddressed: [canonical/lightdm#95](https://github.com/canonical/lightdm/issues/95).
Not self-truncating — worth an occasional manual check.

## 7. Hot-Reloading (`env_reload`)
The `env_reload` function is the manual "Sync Now" button.
It:
1.  Tells systemd to re-read `environment.d` (`systemctl --user daemon-reload`).
2.  Imports the resulting manager environment into the *current* shell (`_env_pull`).
3.  If called inside tmux, pushes it to the current server and its scratchpad server (`_env_sync_tmux`).

It preserves dynamic session values, including values exported by uwsm.
The X11 blanket import is cleared separately at session startup by `96fix-env-precedence`.
The user manager is shared across sessions, so a reload cannot infer ownership from the calling shell's X11 or Wayland variables.

## 8. Omarchy: Wayland via uwsm

This account was checked live on the laptop with Omarchy 4.0.4.
SDDM starts Omarchy's `omarchy.desktop` session, which runs `uwsm start` for Hyprland.
The systemd user manager loads `environment.d` as its static base, and uwsm sources Omarchy's `/usr/share/uwsm/env.d/10-omarchy` during session setup.
That script sets `EDITOR=omarchy-launch-editor --inline` and `TERMINAL=xdg-terminal-exec`, then runs mise activation, which can change `PATH`.
uwsm exports the resulting changes into the user manager.
uwsm also exports compositor variables such as `WAYLAND_DISPLAY` when the session starts; it tracks its exports for cleanup when the session ends.
This path does not run Mint's Xsession scripts or their blanket import and unpin steps.

uwsm sources every `uwsm/env.d/*` file in each config directory, the system ones first, so `~/.config/uwsm/env.d/*` runs after `10-omarchy`, and a same-named file adds to Omarchy's rather than masking it.
Variables that mean something only in the Omarchy session, like `OMARCHY_SCREENSHOT_DIR` in `uwsm/env.d/capture`, go there rather than into `environment.d`, which Mint and SSH or TTY logins also load ([ADR-0058](adr/0058-omarchy-session-env-uwsm.md)).
Hyprland then applies Omarchy's `default/hypr/envs.lua` to everything it starts, and `autostart.lua` imports Hyprland's whole environment into the user manager at session start, so a `hl.env` there overrides both layers above.
That is how `/usr/share/omarchy/bin` came first on the session `PATH`; `hypr/hyprland.lua` restores the session `PATH` after it until Omarchy PR #13351 ships.
Since 4.6, `10-omarchy` dedupes the mise shims with a fork-free prepend instead of `mise activate bash --shims`, so the session `PATH` keeps `environment.d`'s order with the shims appended last by `env-bootstrap`.

`env_reload` reruns the `environment.d` generator and pulls the resulting manager environment into the current shell.
It does not rerun uwsm's session files or remove their overrides.
An `environment.d` change to an overridden name stays masked until the session owner changes or removes its value.
Omarchy's launcher remains the manager's `EDITOR` while `SUDO_EDITOR` follows the selected terminal editor tracked in `tools.conf`.
See [ADR-0051](adr/0051-keep-uwsm-editor-launcher.md).

`PATH` is one of those overridden names: uwsm exports it after mise activation, so a `PATH` change in `environment.d` reaches nothing until the next login, `env_reload` included.
The first bootstrap writes `environment.d` inside a session that started without it, so `yadm/bootstrap` ends by warning to log out when any `environment.d` file is newer than the user manager.

foot, Omarchy's terminal, starts a non-login `$SHELL` by default; `bashrc` relays into a non-login `fish`, which is fine since [ADR-0003](adr/0003-shell-entry-bash-then-fish.md)'s amendment pulls on every interactive fish.
foot's `login-shell=yes` is still avoided: it would prefix commands run with `-e`, which breaks mise shims that dispatch on their name.
herdr panes and the scratchpad shell need no login flag for the same reason: any interactive fish they start pulls the manager env itself, so a server's launch-time env never matters to new panes (`env_reload` still cannot refresh *existing* panes — it pushes to tmux only).

## 8.1 Locale
`12_locale.conf` sets `LC_TIME=en_GB.UTF-8` and leaves `LANG` at `en_US.UTF-8`, so messages stay English while dates and day and month names are Monday-first ([ADR-0091](adr/0091-monday-first-lc-time.md)).
The Omarchy clock's calendar is not one of its consumers: since Omarchy 4.5.0 it takes its default week start from the display language, so `weekStartDay` in `omarchy/shell.json` pins it ([ADR-0108](adr/0108-omarchy-clock-week-start.md)).
It is an ordinary `environment.d` variable, so it obeys §8's rules: the user manager owns it, `hl.env` would shadow it, and uwsm does not override it because nothing else exports `LC_TIME`.
The locale itself is root-owned data in `/usr/lib/locale/locale-archive`; `bootstrap.d/12_locale.sh` enables the `en_GB.UTF-8` line in `/etc/locale.gen` and runs `locale-gen` while `locale -a` still lacks it.

## 9. Cheat Sheet & Verification (For the Future)

### Key Commands
*   `env_reload`: Reload `environment.d` into the user manager and current shell.
    Use this after editing `~/.config/environment.d/*.conf`.
*   `systemctl --user show-environment`: See the systemd user manager's current environment.
*   `locale -a` and `locale -k LC_TIME`: Confirm the locale exists and reports `first_weekday=2` (1 is Sunday); `date +%x` shows whether it is really in effect.
*   `env`: See what your current Shell process believes.

### How to Verify the Sync is Working
1.  **X11 -> Systemd:** Run `systemctl --user show-environment | grep DISPLAY`.
    It should be set (synced via Script 95).
2.  **Systemd -> Shell on Mint:** Open a **new** terminal window and run `echo $EDITOR`.
    It should match `tools.conf` after the interactive-shell pull.

### Troubleshooting "Stale" Variables
If a variable isn't updating in your terminal:
1.  **Check the shell is interactive or login:** Run `status is-interactive` in Fish.
    If it says `no` and `status is-login` also says `no`, this shell inherits instead of pulling.
2.  **Check the manager value:** Run `systemctl --user show-environment`.
    If it is stale after `env_reload`, check for a later dynamic override; the reload no longer removes session values.
3.  **Check the fetch guard:** If `systemctl --user show-environment` itself fails, `_env_pull` keeps the current env — fix the manager before expecting fresh values.

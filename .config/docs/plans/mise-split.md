# Proposal: hooks out of mise, tools split by machine role

Status: drafted 2026-12-31 from a long discussion, nothing built.
Linked from a one-line [BACKLOG](../BACKLOG.md) entry.
Phase 1 stands on its own; phases 2 to 4 wait for the owner's answers under Open questions.

## Goal

The owner wants the dotfiles deployed declaratively on Arch, Debian or anything else, without being locked to Arch.
They also doubt that mise earns its upkeep on `dell`: "I'm using mise here just in case sometime in the future I end up back in a Debian based system".
What they would like from it is a way to install CLI basics on headless servers.

mise does three jobs today: it installs tools, links their files into XDG paths, and runs our scripts when a tool changes.
The third is the misfit: a hook reacts to one installer's event, while a bootstrap step checks state and works whoever installed the tool.

## Direction

- Trust order for a source: signed distro repos, then mise (the project's own release, 24 h release age), then the AUR (anyone can publish; read the PKGBUILD) only when neither has it.
- `dell`: pacman when the official or Omarchy repos have the tool with everything we use, mise otherwise.
- Servers: a short mise list of basics.
- Going back to Debian means restoring the dropped mise entries from git history, judged cheap.

An earlier turn of the discussion recommended the opposite, keeping one shared mise list, because moving tools meant declaring each twice.
That objection falls away only if servers do not need the moved tools, hence the questions below.

## Phase 1: replace the two tool hooks

| Hook | Does today | Replacement |
|---|---|---|
| `mise/tasks/herdr-integrations` (128 lines; postinstall of `claude` and `herdr`, also called by `pi-postinstall` and `system-install`) | installs agent integrations, links Herdr's skill and docs into Claude's, pi's and this repo's skill folders | a bootstrap step |
| `mise/tasks/pi-postinstall` (125 lines; postinstall of `pi`) | reapplies patches, rebuilds bundles, checks extension peers against pi's version, syncs Herdr | `pi/agent/extensions/patch-drift.ts` plus the Herdr step |
| `mise/tasks/system-install` (371 lines; global postinstall) | links binaries, man pages and completions | stays, mise needs it for whatever it installs |

Herdr step:

- `herdr --skill` prints the same text as the downloaded `SKILL.md` (compared 2026-12-28, 0.9.5), so it can write the skill for each agent present.
- `herdr integration status` lists what is outdated and `herdr integration install <name>` fixes it; keep the script's rule of never uninstalling, because the claude uninstaller rewrites the tracked `settings.json`.
- Keep the `flock`, and sourcing `environment.d/10_xdg.conf` for the agent roots.
- The `.mdx` docs linked under `herdr-config/references/` go; `herdr/SKILL-config.md` must point to <https://herdr.dev/llms.txt> instead.
- Drop the `[herdr]` assets in `tool-extras.toml` and the call in `system-install`; completions come from `herdr completion fish`.

pi check:

- `patch-drift.ts` already reapplies reverted patches and rebuilds bundles at session start, but only when it finds patch drift.
- Add the peer check (the Node program inside `pi-postinstall`), and a bundle rebuild when pi's version changed.
- It then also catches an extension update, which the postinstall misses.
- `yadm/bootstrap.d/pi/patches.sh` already covers a fresh machine; check that it builds the bundles too.

Accepted losses: Herdr's integrations refresh at `omarchy update` or `yadm bootstrap`, not when Herdr lands, and pi warns at its next start instead of failing the install.

Also mentioning the scripts: `yadm/bootstrap`, `yadm/bootstrap-test`, `yadm/bootstrap.d/omarchy##distro.omarchy/skills.sh`, `pi/agent/patches/{reapply-all.sh,rebase.py}`, `docs/packages.md`, a `BACKLOG.md` entry on the ask bridge.

Done when: neither script nor its `postinstall` keys remain, `yadm/bootstrap-test` passes, the step is silent on a second run, both agents show state in Herdr, and a faked too-old pi version makes pi warn.

## Phase 2: find out what `nuc` needs

Read-only over SSH, not done yet: tools installed, and when `claude` and `pi` last ran there.
Known from this repo: Herdr is used on `nuc` (saved machine, scratchpad popup), and Claude and pi both ran there on 2026-11-27 (ADR-0138's Corrections).

## Phase 3: split the tools

Repo versions checked 2026-12-31; recheck before moving.

| Tools | `dell` | Servers |
|---|---|---|
| the basics in `packages.toml` | pacman, as now | mise, as now |
| `zoxide`, `usage` | pacman | mise |
| `herdr` | pacman | mise on `nuc` |
| `claude` (`claude-code`), `pi` (`pi-coding-agent`) | pacman | mise on `nuc`, only if phase 2 says so |
| `biome`, `bash-language-server`, `yaml-language-server`, `lua-language-server`, `ruff`, `shellcheck`, `shfmt`, `stylua`, `taplo` (`taplo-cli`), `tree-sitter` (`tree-sitter-cli`), `ty`, `esbuild`, `aichat` | pacman | none |
| `tpack`, `argc` | mise, not in the repos | mise; `argc` runs `~/bin/tool` and `~/bin/clipboard` |
| `gmailctl`, `clasp`, `xdg-ninja`, `fish-lsp`, `code-review-graph` | mise, not in the repos | none |

- `herdr`, `zoxide`, `usage` and `tree-sitter-cli` are already installed twice on `dell`, once by each.
- Versions that go back: `yaml-language-server` 2.0.0 to 1.24.0, `ty` 1.5.0 to 1.0.0, `usage` 8.0.0 to 7.3.0; the rest are close or equal.
- `esbuild` must follow `pi` wherever it goes, since the bundler needs it.
- `usage` from pacman lacks fish completions; `zoxide` needs its `init fish --cmd cd` line in the fish config, which `system-install` generates today.
- pi's `selfUpdateCommand` is `mise up pi` in the tracked `settings.json`; it needs a value that works per machine.
- `mise/conf.d/omarchy.toml` or the Arch variant of `packages.toml` holds the pacman entries; how a server differs from a desktop on the same distro still needs a yadm class or similar.
- `pnpm` is pinned in `dell`'s untracked `config.toml`; ask before touching it.

## Phase 4: clean up and record

- Delete old versions of `claude` (2.8 GB) and `pi` (1.2 GB) under `~/.local/share/mise/installs`, after checking `/proc/*/exe` for running sessions.
  This closes or narrows the "Old tool versions pile up" entry in `BACKLOG.md`.
- Write the ADR: the boundary and the trust order.
  It supersedes ADR-0060 and ADR-0112 (whose rule that no tool sets `auto_update` must be restated) and touches ADR-0048 and ADR-0105.
- Update `docs/packages.md`.

## Open questions

1. Does `nuc` need Claude and pi, for instance when started from the phone or while `dell` sleeps?
2. Are the older `yaml-language-server` and `ty` acceptable, or do they stay in mise with a comment?
3. Is phase 3 still wanted once phase 1 is done? Nothing is broken today, and phase 1 is where most of the upkeep goes away.

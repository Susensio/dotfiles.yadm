# ADR-0143: Update marketplace plugins unreviewed after omarchy update

Status: Accepted
Date: 2026-12-01

## Context

`omarchy update` never updates plugins under `~/.config/omarchy/plugins/`: the installed hyprmoncfg plugin sat at 2.7.0 while its binary moved through pacman, and nothing in the update calls `omarchy-plugin-update`.
Upstream knows: [#10021](https://github.com/omacom/omarchy/issues/10021) asks to fold plugin updates in, with open pull requests [#7136](https://github.com/omacom/omarchy/pull/7136) and [#18868](https://github.com/omacom/omarchy/pull/18868), and its thread objects that updating third-party code automatically is a security risk.
Plugins run unsandboxed inside `omarchy-shell`, so a pull is unreviewed code execution.
The alternatives were updating by hand, a hook that only notified, and a hook that pulled.
The notify-only hook is the safer one; the unattended pull was chosen for the cost of staying stale.

## Decision

A post-update hook runs `omarchy plugin update --yes`, which fast-forwards each git checkout, validates its manifest and rolls back a failing one.
Its failure status is ignored, because the closing rescan's 2 s timeout ([#11115](https://github.com/omacom/omarchy/issues/11115)) fails the command after a good update.

## Consequences

Plugins follow upstream HEAD at every `omarchy update`, with no diff review and no pin; a compromised or broken push reaches this desktop at the next update.
A local edit in a clone blocks that plugin's fast-forward, so a hand-edited plugin should be a copy under its own id.
Running shell plugins are not guaranteed to reload cleanly ([#12859](https://github.com/omacom/omarchy/issues/12859)); `omarchy restart shell` follows an update that changed one.
Retire the hook when upstream's opt-in toggle ([#18868](https://github.com/omacom/omarchy/pull/18868)) ships, or switch it to notify-only if a plugin misbehaves.

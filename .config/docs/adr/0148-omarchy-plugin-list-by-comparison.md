# ADR-0148: Compare Omarchy plugin clones with their declared sources in maintenance instead of patching lifecycle hooks into Omarchy

Status: Accepted
Date: 2026-12-28
Supersedes: [ADR-0072](0072-omarchy-plugin-source-declaration.md)

## Context

[ADR-0072](0072-omarchy-plugin-source-declaration.md) kept `omarchy/plugins.conf` current by hooks on plugin add and remove.
Omarchy emitted no such events, so two of its commands were patched as root after every update, and two hooks with a shared library did the writing, for a list of five lines that changed a few times a year.
The upstream change ([#13743](https://github.com/omacom/omarchy/pull/13743)) was still open after three months.
`maintenance` ([ADR-0096](0096-maintenance-report-from-tracked-links.md)) already reported local drift after each update.

## Decision

The list is edited by hand, and `maintenance` compares it with the installed clones, printing the lines to change when they disagree.
The patches, hooks and library are gone.
Bootstrap still installs a declared plugin a machine never had; it records the ones it has seen, and one that was seen and is missing counts as removed on purpose and is only reported.
What stands from ADR-0072: clones are ignored one by one, plain-file plugins are tracked, placement stays in `omarchy/shell.json`, and nothing infers a declaration from the plugin directory.

## Consequences

Two root patches fewer to reapply and rebase.
A plugin added and never declared is missing from a new machine until someone acts on the report.
A clone deleted by accident is no longer restored by the bootstrap; the report names it and the command that brings it back.
Source URLs are no longer screened for embedded credentials, since a person writes them.

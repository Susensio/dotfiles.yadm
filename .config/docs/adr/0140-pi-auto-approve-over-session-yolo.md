# ADR-0140: Use the permission system's own auto-approve instead of a session-yolo link

Status: Accepted
Date: 2026-11-30
Supersedes: [ADR-0081](0081-pi-session-yolo-always-ask.md)

## Context

[ADR-0081](0081-pi-session-yolo-always-ask.md) built a per-session `/yolo` as a local authorizer link because `pi-permission-system` 36.2.0 had only a config-file `yoloMode`, which every session re-read.
A link has a structural limit: the chain owner caps its `allow` on the `path` and `external_directory` families to `defer`, so `/yolo` still prompted for every path outside the working directory (all 26 manual prompts in the review log were `external_directory`).
A patch exempting one link from the cap was built and verified, then dropped before it was committed.

The same day's research found that 45.0.0 (2026-11-27, gotgenes/pi-packages#1118) replaced `yoloMode` with auto-approve: `pi --auto-approve` or `/permission-system:auto-approve`, in memory and per session, applied as a terminal after the whole chain, so the cap never applies.
A rule's or link's `deny` still denies, and links now see the asks they never saw under yolo.
The installed 42.2.1 moved to 46.1.0; the `cd ~` patch still applied and the bundle rebuilt.

## Decision

Delete the `session-yolo` extension and its footer entry, drop `yoloMode` (no longer read) and `session-yolo` from the permission config, and use auto-approve.
The chain is `["always-ask", "auto-review"]`.

[ADR-0081](0081-pi-session-yolo-always-ask.md)'s other half stands: `always-ask` still puts a listed command to the operator and its answer is final.

## Consequences

`--auto-approve` and `/permission-system:auto-approve` approve `path` and `external_directory` asks too, for one session, and nothing is written to a file.
Verified headless: with the flag an external read and write are approved by `auto_approve` (setter `flag`); without it the ask reaches the terminal.

Auto-approve runs after the chain, so `always-ask` still prompts for a listed command under it, where `/yolo` bypassed it.
The auto-reviewer also runs on every ask first (about 1-2 s each) and its `deny` stands, so this is not a bypass of the reviewer: a command its hard or soft deny policy rejects is still refused.
The `/yolo` and `--yolo` names are gone.

The status bar shows `auto-approve` through the permission system's own status key, which the footer already listed.
`report.py` reads `auto_approve` as a decider and no longer expects yolo to hide dead rules, since an auto-approved decision reports the asking rule's pattern.
[ADR-0130](0130-remote-pi-phone-permissions.md) names `/yolo` and the old chain; read `/permission-system:auto-approve on` there.

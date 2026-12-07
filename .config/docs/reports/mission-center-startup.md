# Mission Center slow startup

Measured 2026-12-08 on `dell` with mission-center 1.2.0-1, content shown on the Apps page.

| Build | AC | Battery |
| --- | --- | --- |
| 1.2.0 | 0.8 s | 2.4 s |
| 1.2.0, PNG icons decoded by GTK | 0.8 s | 2.3 s |
| 1.2.0, SVG icons skipped | not run | 1.5 s |

App icons were decoded on the UI thread through glycin's sandboxed loader.
No flag or setting helped, so Resources replaced it as the task manager.

[MR !550](https://gitlab.com/mission-center-devs/mission-center/-/merge_requests/550) moved the decoding to a background thread.
It was merged into `main` on 2026-10-07, after v1.2.0 (2026-07-24), and was not measured here.

## Open

- When 1.2.1 or later reaches `extra` with !550, time it on battery against 2.4 s, decide whether to switch back, then delete this report.

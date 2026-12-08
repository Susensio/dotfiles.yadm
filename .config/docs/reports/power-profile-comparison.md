# Power profile comparison

Measured 2026-12-08 on `dell`, on AC, with the usual background load (chromium, Hermes, pi; about 25% CPU busy).
Energy is RAPL package (`intel-rapl:0`) over each phase; two rounds in opposite profile order, rounds within 3%.
`psys` (`intel-rapl:1`) reads below the package here, so it is not used.

| Profile | Idle 90 s | Fixed CPU task (3 × `sha256sum` of 1 GiB) | Resources start |
| --- | --- | --- | --- |
| `power-saver` | 4.0 W | 7.4 s, 36 J | 1.75 s |
| `balanced` | 6.9 W | 2.1 s, 50 J | 0.55 s |
| `performance` | 12.6 W | 2.1 s, 60 J | 0.50 s |

- Package idle draw is the large term: `balanced` costs about 3 W more than `power-saver` with the same workload, a 70% increase.
  The task's own energy favours `power-saver` too (36 J against 50 J), before counting the 5 s that `balanced` then spends idle.
- `power-saver` is why Resources takes 1.75 s: the same work runs 3.5× slower.
- Package power is not wall power; the screen, radios and SSD are not in it.

## Open

- `~/bin/power-log` (timer `power-log.timer`, every minute) appends to `~/.local/state/power-log.csv`: status, profile, battery draw (discharging only), package power, backlight, busy %.
  Switch profiles normally for a week, then run `power-log summary` and compare battery draw per profile at similar busy % and backlight.
- Then decide the battery profile and remove the logger: `systemctl --user disable --now power-log.timer`, delete the two untracked units in `systemd/user/` (`.gitignore` ignores that directory; the units exist on this machine only), `bin/power-log` and this report.

# Power profiles

Measured on `dell` with power-profiles-daemon (`intel_pstate`), 2026-12-08 to 2026-12-15; Omarchy's per-source handling is in [omarchy.md](omarchy.md#power-profiles).

## Choice

`balanced` on battery, `performance` on AC.

At 10-30% CPU busy on battery, `balanced` drew 11.1 W against `power-saver`'s 10.8 W, about 3% more, while Resources started in 0.55 s instead of 1.75 s.
`performance` drew 14.4 W in the same band, 2-3 W above the others at light load.

## Measurements

On AC with the usual background load (chromium, Hermes, pi; about 25% CPU busy), RAPL package power:

| Profile | Idle | Fixed CPU task (3 x `sha256sum` of 1 GiB) | Resources start |
| --- | --- | --- | --- |
| `power-saver` | 4.0 W | 7.4 s, 36 J | 1.75 s |
| `balanced` | 6.9 W | 2.1 s, 50 J | 0.55 s |
| `performance` | 12.6 W | 2.1 s, 60 J | 0.50 s |

- `power-saver` runs CPU-bound work about 3.5x slower, which is why a short GTK start such as Resources takes 1.75 s on it.
- Package power is not wall power; the screen, radios and SSD are not in it. `intel-rapl:1` (`psys`) reads below the package here, so it is not used.
- Battery draw (`current_now` x `voltage_now`) on battery, one row a minute for a week, grouped by CPU busy %:

| Busy | `power-saver` | `balanced` | `performance` |
| --- | --- | --- | --- |
| under 10% | 11.3 W | 8.1 W | 12.8 W |
| 10-30% | 10.8 W | 11.1 W | 14.4 W |
| over 30% | 12.8 W | 13.8 W | 14.1 W |

- The under-10% row contradicts itself (`balanced` below `power-saver`): the screen, Wi-Fi and similar loads, not the profile, dominated it. Only 10-30% had enough rows for both profiles to compare.

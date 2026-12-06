# Hermes Desktop: local terminal and default palette

Status: investigation, no decision recorded
Date: 2026-11-30
Versions: hermes-agent 0.23.5 (desktop bundle built 2026-11-28), Omarchy theme `gruvbox-classic`, Hermes connection `hermes.home.arpa` (remote, OAuth)

## Question

Hermes Desktop connects to a gateway on `nuc`, but its terminal pane runs a shell on this laptop, and that pane paints VS Code's default ANSI palette instead of the Omarchy theme.
Both symptoms were reported as one problem; they are independent.

## Finding 1: the pane is local because the connection is URL-shaped

`~/.config/Hermes/connections.json` registers `nuc` as `kind: "remote"` with `url: https://hermes.home.arpa` and `authMode: oauth`.
Only an SSH-kind connection carries a shell transport: `shellGatewayFor()` (`apps/desktop/src/app/right-sidebar/terminal/terminal-gateway.ts:21`) maps every non-SSH source to `LOCAL_CONNECTION_ID`, and `terminalGatewayTarget()` (`electron/terminal-gateway-target.ts:44`) answers `no-shell` for URL/token/cloud gateways, so a terminal is never spawned locally under the remote's name.

`terminal.backend: local` in `~/.config/hermes/config.yaml` is a different setting — the agent's tool backend on the gateway host — and has no bearing on the pane.

The fix is a registry entry, not code: Settings → Gateways → Registered gateways → Add → **SSH** (`user@host:22`, optional explicit Hermes path), then open shells from the **+** chevron or a right-click on **+** (`rail-new-terminal.tsx`).
One `hermes serve` runs per host and multiplexes profiles (`electron/backend-discovery.ts:3`), so an SSH entry attaches to the running backend rather than starting a second one.
The user opted to add this themselves; nothing was changed here.

## Finding 2: the palette has one consumer and three producers, and the file-backed producer has no ANSI

The pane's colors come from exactly one place: `theme.darkTerminal ?? theme.terminal` (`src/app/right-sidebar/terminal/use-terminal-session.ts:92`, mirrored in `use-agent-terminal.ts:38`), overlaid on a fixed table in `selection.ts`.
Producers of a `DesktopTheme`:

- Built-ins (`src/themes/presets.ts`): 5 of 12 ship a `terminal`/`darkTerminal` block (github, nous, catppuccin, everforest, solarized).
- VS Code import (`src/themes/vscode.ts:148` `extractTerminalPalette`): lifts `terminal.ansi*`, all-or-nothing on the base eight.
- Skin conversion (`src/themes/skin.ts`): returns `{colors, darkColors, customCSS}` and never sets `terminal`.

The active theme is the skin `omarchy`, rendered by Omarchy into `~/.local/state/omarchy/current/theme/hermes.yaml` and copied to `~/.config/hermes/skins/omarchy.yaml`; Electron reads that file for the boot paint (`electron/local-skin.ts`) and the gateway resolves the same skin for a connected session.
Skin `colors` pass through the gateway verbatim (`gateway/session_skin.py`) and are not validated (`hermes_cli/skin_engine.py`), so unknown keys survive the wire and are dropped only by the converter.
Every other surface is themed from this file; the terminal pane is not, which is the whole defect.

### The missing wire: no file-backed theme input

A VS Code theme file would work — the importer understands ANSI — but the app can only obtain one from the marketplace: `preload.ts:757` exposes `fetchMarketplace`/`searchMarketplace` and nothing else, and `installVscodeThemeFromText()` (`src/themes/install.ts:20`) is called from nowhere.
No `themes/` directory is scanned, and there is no `localTheme` boot read (only `localSkin`).
Hand-writing the theme store does not stick either: `hermes-desktop-theme-v2` and `hermes-desktop-user-themes-v1` are machine preferences (`src/lib/ui-preferences/keys.ts`), whose store of record is `~/.config/hermes/ui-preferences.json`; `bootRenderer()` hydrates from that store before the app's module graph loads (`lib/ui-preferences/boot.ts`, `sync.ts:137`), so a raw `localStorage` write is reverted on the next launch.

### Prior art on this machine

Omarchy themes foot from a file *and* at runtime: `omarchy-theme-set-foot` renders `foot.ini` for new instances and pushes `omarchy-theme-osc` into the running foot children's ptys.
The pane has the runtime half only, because it has no file half.
Omarchy already renders `vscode-theme.json` for VS Code with the complete `terminal.ansi*`, `terminal.foreground` and `terminalCursor.foreground` set — the exact format Hermes' importer reads, with no path to deliver it.

### Upstream state

No issue and no PR describe this gap.
Adjacent work: #81360 (Theme Forge) registers themes with a complete 16-slot ANSI palette through the plugin SDK's `THEMES_AREA`, which proves the seam exists and is accepted; #130738 touches per-variant ANSI in the marketplace importer; #142616 exposes plugin colour atoms; #148519 asks the opposite for the TUI (use the emulator's palette).
The canonical token list is already a union of per-surface families — `voice_status_bg`, `input_rule`, `session_label` are CLI/TUI-only — so a desktop-only family would not be unprecedented.

## Options examined

| Option | Verdict |
|---|---|
| OSC 4 from inside the pane (installed today) | Works, measured: the hook wrote the palette into both open panes; a new pane adopts it at shell start. In-band runtime coloring, needs one shell rc line for panes opened after a switch. |
| `HERMES_DESKTOP_SHELL` wrapper | App-level spawn hook (`electron/terminal-ipc.ts:140`), no app patch, but the tab label becomes the wrapper's basename and it needs an `environment.d` line plus a restart. |
| Desktop plugin via `THEMES_AREA` | No patch and correct new panes, but a renderer plugin cannot read a theme file, so the palette would be re-derived; wrong owner for a machine theme, and opt-in per user (`defaultEnabled: false`). |
| Derive ANSI in `skinToDesktopTheme()` | Generic and free for every skin, but invents hues: 6 of 16 slots (the brights) would be mixes rather than authored values. |
| Explicit `ansi_*` skin tokens | Exact and additive, but grows a cross-surface contract with a family only the emulator surface reads. |
| **Palette file for the terminal (recommended)** | The emulator's palette is emulator config, as in kitty/alacritty/foot/VS Code. No derivation, no skin-token growth, and the file already exists on this machine. |

## Recommended PR

Add one local setting, `terminal.palette_file`, beside `terminal.font_family` (`use-hermes-config.ts:162`), naming a VS Code color theme whose `terminal.*` keys supply the pane's palette.

- Read it from the **local** Hermes home, not the connected gateway's: the pane renders on this machine, the same reasoning `electron/local-skin.ts` documents for the boot skin.
- Reuse `extractTerminalPalette` (export it) and `parseVscodeTheme`; watch the file's mtime and repaint, using the `fs.watchFile` pattern from `electron/gateway-connections-store.ts:972`.
- Cascade: `palette_file` → active theme's `terminal`/`darkTerminal` → built-in default, so marketplace themes keep working and nothing changes for users who don't set the key.
- `terminalTheme()` already overlays partial palettes, so no rendering changes are needed.

Estimated diff: about +280/−10 across 11 files — one new electron module (~85) with its test (~75), a small store (~35), ~30 lines of IPC/preload/typing, ~25 lines in the two terminal hooks and `vscode.ts`, ~18 lines of docs.
No change to `themes/skin.ts`, `SKIN_COLOR_TOKENS`, `themes/types.ts`, the CLI or the TUI.

Once it ships, this machine's whole integration is one config line pointing at `~/.local/state/omarchy/current/theme/vscode-theme.json`, which Omarchy re-renders on every theme set; no hook, no shell rc, no OSC.

## Current state of this machine

The interim bridge, committed with this report:

- `bin/omarchy-palette` — `adopt` (emit the palette into a pane's tty when `TERM_PROGRAM=Hermes`) and `push` (write into every open Hermes pane's pty).
- `omarchy/hooks/theme-set.d/palette` — calls `omarchy-palette push` on a theme switch; the same mechanism Omarchy uses for foot.
- `fish/conf.d/30_omarchy_palette.fish` — one generic line, `omarchy-palette adopt`; it names no terminal, the rule lives in the script.
- `docs/omarchy.md` — one line recording why Hermes needs OSC 4 and where the two emits live.

Measured: `omarchy-theme-osc` costs about 8 ms per call; the hook wrote the palette into `/dev/pts/22` and `/dev/pts/27`; `adopt` emits under `TERM_PROGRAM=Hermes` and nothing under `TERM_PROGRAM=foot`.
Not observed in the running app: the pane's appearance after a push was never seen from this session.

## Disposition when closing

Either file the recommended PR and keep the bridge until it ships, or drop the bridge — in which case the `docs/omarchy.md` line and the three files above are deleted together, leaving the pane on the default palette.
This report goes when either has happened.

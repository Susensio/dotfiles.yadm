-- Cross-layer scheme: docs/keybinds.md; Omarchy defaults off in hypr/hyprland.lua.
require("default.hypr.bindings.media")
require("default.hypr.bindings.clipboard")

-- Focus (crosses monitors)
o.bind("SUPER + H", "Focus left", hl.dsp.focus({ direction = "l" }))
o.bind("SUPER + J", "Focus down", hl.dsp.focus({ direction = "d" }))
o.bind("SUPER + K", "Focus up", hl.dsp.focus({ direction = "u" }))
o.bind("SUPER + L", "Focus right", hl.dsp.focus({ direction = "r" }))

-- Workspaces; keycodes survive keyboard-layout changes.
o.bind("SUPER + I", "Previous workspace", hl.dsp.focus({ workspace = "e-1" }))
o.bind("SUPER + O", "Next workspace", hl.dsp.focus({ workspace = "e+1" }))
o.bind("SUPER + CTRL + TAB", "Former workspace", hl.dsp.focus({ workspace = "previous" }))
-- Digit 0 (code:19) is workspace 10, pinned to the side monitor by the hyprmoncfg profile.
for workspace = 1, 10 do
  local key = "code:" .. tostring(workspace + 9)
  o.bind("SUPER + " .. key, "Workspace " .. workspace, hl.dsp.focus({ workspace = tostring(workspace) }))
  o.bind("SUPER + SHIFT + " .. key, "Move window to workspace " .. workspace,
    hl.dsp.window.move({ workspace = tostring(workspace) }))
end

-- Window
o.bind("SUPER + Q", "Close window", hl.dsp.window.close())
-- Cycling reaches floating windows that directional focus skips.
o.bind("SUPER + TAB", "Next window", function()
  hl.dispatch(hl.dsp.window.cycle_next())
  hl.dispatch(hl.dsp.window.bring_to_top())
end)
o.bind("SUPER + SHIFT + TAB", "Previous window", function()
  hl.dispatch(hl.dsp.window.cycle_next({ next = false }))
  hl.dispatch(hl.dsp.window.bring_to_top())
end)
o.bind("SUPER + Z", "Maximize", hl.dsp.window.fullscreen({ mode = "maximized" }))
o.bind("SUPER + SHIFT + Z", "Full screen", hl.dsp.window.fullscreen({ mode = "fullscreen" }))
o.bind("SUPER + T", "Float or tile", hl.dsp.window.float({ action = "toggle" }))
o.bind("SUPER + backslash", "Switch split direction", hl.dsp.layout("togglesplit"))
o.bind("SUPER + mouse:272", "Move window", hl.dsp.window.drag(), { mouse = true })
o.bind("SUPER + mouse:273", "Resize window", hl.dsp.window.resize(), { mouse = true })
o.bind("SUPER + mouse_down", "Next workspace", hl.dsp.focus({ workspace = "e+1" }))
o.bind("SUPER + mouse_up", "Previous workspace", hl.dsp.focus({ workspace = "e-1" }))

-- Window actions
-- The letter names where the border goes, as in tmux's resize-pane: Resize right
-- on a right-hand window narrows it.
o.bind("SUPER + CTRL + H", "Resize left", hl.dsp.window.resize({ x = -40, y = 0, relative = true }), { repeating = true })
o.bind("SUPER + CTRL + J", "Resize down", hl.dsp.window.resize({ x = 0, y = 40, relative = true }), { repeating = true })
o.bind("SUPER + CTRL + K", "Resize up", hl.dsp.window.resize({ x = 0, y = -40, relative = true }), { repeating = true })
o.bind("SUPER + CTRL + L", "Resize right", hl.dsp.window.resize({ x = 40, y = 0, relative = true }), { repeating = true })
-- Dwindle only swaps. With nothing that way, togglesplit turns the pair and the
-- swap then lands this window on the pressed side.
local function move_window(direction)
  if hl.dispatch(hl.dsp.window.swap({ direction = direction })).ok then return end
  if not hl.dispatch(hl.dsp.layout("togglesplit")).ok then return end
  hl.dispatch(hl.dsp.window.swap({ direction = direction }))
end
o.bind("SUPER + SHIFT + H", "Move window left", function() move_window("l") end)
o.bind("SUPER + SHIFT + J", "Move window down", function() move_window("d") end)
o.bind("SUPER + SHIFT + K", "Move window up", function() move_window("u") end)
o.bind("SUPER + SHIFT + L", "Move window right", function() move_window("r") end)
o.bind("SUPER + ALT + H", "Window to left monitor", hl.dsp.window.move({ monitor = "l" }))
o.bind("SUPER + ALT + J", "Window to lower monitor", hl.dsp.window.move({ monitor = "d" }))
o.bind("SUPER + ALT + K", "Window to upper monitor", hl.dsp.window.move({ monitor = "u" }))
o.bind("SUPER + ALT + L", "Window to right monitor", hl.dsp.window.move({ monitor = "r" }))
o.bind("SUPER + SHIFT + ALT + H", "Workspace to left monitor", hl.dsp.workspace.move({ monitor = "l" }))
o.bind("SUPER + SHIFT + ALT + J", "Workspace to lower monitor", hl.dsp.workspace.move({ monitor = "d" }))
o.bind("SUPER + SHIFT + ALT + K", "Workspace to upper monitor", hl.dsp.workspace.move({ monitor = "u" }))
o.bind("SUPER + SHIFT + ALT + L", "Workspace to right monitor", hl.dsp.workspace.move({ monitor = "r" }))

-- Apps
o.bind("SUPER + RETURN", "Terminal", { omarchy = "terminal" })
-- tm creates/attaches `main`, or opens sessionizer when called from $HOME
o.bind("SUPER + SHIFT + RETURN", "Tmux", { launch = "omarchy-launch-terminal tm" })
o.bind("SUPER + CTRL + RETURN", "Herdr", { omarchy = "terminal-herdr" })
o.bind("SUPER + W", "Slim browser", { webapp = "https://www.google.com/" })
o.bind("SUPER + SHIFT + W", "Browser", { omarchy = "browser" })
o.bind("SUPER + E", "File manager", { omarchy = "filemanager" })

-- The agent pad itself is declared in hypr/pads.lua.
o.bind("SUPER + SHIFT + A", "Claude", "omarchy-agent --claude")

o.bind("XF86Calculator", "Calculator", { launch = "omacalc" })
o.bind("SUPER + SPACE", "Omarchy menu", "omarchy-menu toggle")
o.bind("SUPER + SHIFT + slash", "Keybindings", "omarchy-menu-keybindings")

-- System
-- omarchy-sleep-lock.service secures the session before suspend (ADR-0069).
-- BUG: code:160 is XF86ScreenSaver; hl.bind resolves that name to the wrong keysym (hyprwm/Hyprland#5892, discussion 16586). Use the name once fixed.
o.bind("code:160", "Lock system (MX Keys lock key, via keyd)", "omarchy-system-lock", { locked = true })
o.bind("XF86PowerOff", "Suspend", "systemctl suspend-then-hibernate", { locked = true })
o.bind("CTRL + XF86PowerOff", "Lock system", "omarchy-system-lock", { locked = true })
o.bind("SUPER + XF86PowerOff", "System menu", "omarchy-menu toggle system", { locked = true })
o.bind("ALT + XF86PowerOff", "Screensaver", "omarchy-launch-screensaver force", { locked = true })
-- The same chord closes Resources again.
o.bind("SUPER + ESCAPE", "Activity", function()
  local window = hl.get_active_window()
  if window and window.class == "org.gnome.Resources" then
    hl.dispatch(hl.dsp.window.close())
  else
    hl.exec_cmd("omarchy-launch-or-focus org.gnome.Resources 'uwsm-app -- resources'")
  end
end)
-- btop hardcodes Esc to its menu, so the launcher closes it again.
o.bind("SUPER + ALT + ESCAPE", "Activity (btop)", function()
  local window = hl.get_active_window()
  if window and window.class == "org.omarchy.btop" then
    hl.dispatch(hl.dsp.window.close())
  else
    hl.exec_cmd("omarchy-launch-or-focus-tui btop")
  end
end)
o.bind("switch:on:Lid Switch", nil, "omarchy-system-lid-close", { locked = true })
o.bind("switch:off:Lid Switch", nil, "omarchy-hyprland-monitor-clamshell", { locked = true })
o.bind("SUPER + comma", "Dismiss last notification", "omarchy-shell notifications dismissOne")
o.bind("SUPER + SHIFT + comma", "Dismiss all notifications", "omarchy-shell notifications dismissAll")
o.bind("SUPER + CTRL + comma", "Notification history", "omarchy-shell notifications showHistory")
o.bind("SUPER + ALT + comma", "Act on newest notification", "omarchy-shell notifications act")
o.bind("SUPER + CTRL + SHIFT + comma", "Notification keyboard control", "omarchy-shell notifications keyboard")

-- Bar panels
o.bind("SUPER + CTRL + W", "Wi-Fi panel", "omarchy-shell shell toggle omarchy.network")
o.bind("SUPER + CTRL + B", "Bluetooth panel", "omarchy-shell shell toggle omarchy.bluetooth")
o.bind("SUPER + CTRL + A", "Audio panel", "omarchy-shell shell toggle omarchy.audio")
o.bind("SUPER + CTRL + D", "Display panel", "omarchy-shell shell toggle omarchy.monitor")
o.bind("SUPER + CTRL + P", "Power panel", "omarchy-shell shell toggle omarchy.power")

-- Dictation: Insert holds to record, Shift + Insert toggles a latched session;
-- Alt adds the same keys in Spanish. Each start sets the language first, so it
-- stays on the last one used until the next start. The hold labels are
-- Omarchy's stock strings; Superwhisper matches them to report the hold.
local function dictate(lang, action)
  return "bash -c 'superwhisper general set language \"\\\"" .. lang .. "\\\"\" >/dev/null; omarchy-dictation " .. action .. "'"
end
o.bind_hold("Insert", "Start dictation (push-to-talk)", dictate("en", "start"), "Stop dictation (push-to-talk)", "omarchy-dictation stop")
o.bind("SHIFT + Insert", "Toggle dictation", dictate("en", "toggle"))
o.bind_hold("ALT + Insert", "Start Spanish dictation (push-to-talk)", dictate("es", "start"), "Stop Spanish dictation (push-to-talk)", "omarchy-dictation stop")
o.bind("ALT + SHIFT + Insert", "Toggle Spanish dictation", dictate("es", "toggle"))

-- Laptop display; code:235 is xkb for KEY_SWITCHVIDEOMODE (evdev 227), sent by keyd for the F8 key (Super+P).
o.bind("code:235", "Toggle laptop display", "omarchy-hyprland-monitor-internal toggle")

-- Themes
o.bind("SUPER + CTRL + T", "Theme menu", "omarchy-menu toggle theme")
o.bind("SUPER + ALT + T", "Toggle gruvbox classic dark/light", "bash -lc '[[ $(<~/.local/state/omarchy/current/theme.name) == gruvbox-classic-light ]] && omarchy theme set gruvbox-classic || omarchy theme set gruvbox-classic-light'")

-- Power profile
o.bind("SUPER + ALT + P", "Cycle power profile", "omarchy-powerprofiles-cycle")

-- Radio toggles
o.bind("SUPER + ALT + W", "Toggle wifi", "bash -lc '[[ $(nmcli -t -f WIFI radio) == enabled ]] && nmcli radio wifi off || nmcli radio wifi on'")
o.bind("SUPER + ALT + B", "Toggle bluetooth", "omarchy-bluetooth-power toggle")
o.bind_toggle("SUPER + ALT + N", "Toggle nightlight", "nightlight")
o.bind_toggle("SUPER + ALT + I", "Toggle locking on idle", "idle")

-- Cursor zoom
o.bind("SUPER + ALT + Z", "Zoom in", function()
  hl.config({ cursor = { zoom_factor = (hl.get_config("cursor.zoom_factor") or 1) + 1 } })
end)
o.bind("SUPER + ALT + SHIFT + Z", "Reset zoom", function()
  hl.config({ cursor = { zoom_factor = 1 } })
end)

-- Capture
o.bind("PRINT", "Screenshot", "omarchy-capture-screenshot")
o.bind("SUPER + PRINT", "Capture menu", "omarchy-menu toggle capture")
o.bind("SHIFT + PRINT", "Extract text (OCR)", "omarchy-capture-text")
o.bind("CTRL + PRINT", "Scan QR code", "omarchy-capture-qr")
o.bind("ALT + PRINT", "Color picker", "pkill hyprpicker || hyprpicker -a")
require("hypr.region-picker")

-- Omarchy Find file search overlay
o.bind("SUPER+F", "Find files & folders", "omarchy-shell shell toggle jesseburlamaque.omarchy-find")

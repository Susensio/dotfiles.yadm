-- Zen mode: Super + Z maximizes into a centred column (ADR-0076).
local palette = require("omarchy.current.theme.hypr-palette")

hl.config({
  -- Omarchy's 1 hands the zoom to the next window that takes focus.
  misc = { on_focus_under_fullscreen = 2 },

  -- TODO: drop once Hyprland clears the dim over the gaps after unzoom without full-monitor damage.
  debug = { damage_tracking = 1 },
})

-- Maximize is otherwise invisible.
o.window(
  { fullscreen_state_internal = 1 },
  { border_color = palette.maximize_border, dim_around = true }
)

-- f[1] matches a workspace with a maximized window: wider side gaps give it the zen ratio.
local zen_ratio = 4 / 3
local gap = hl.get_config("general.gaps_out")
local monitor = hl.get_active_monitor()
local side = gap.left
if monitor then
  local height = monitor.height / monitor.scale - monitor.reserved.top - monitor.reserved.bottom - gap.top - gap.bottom
  side = math.max(gap.left, math.floor((monitor.width / monitor.scale - height * zen_ratio) / 2))
end
hl.workspace_rule({ workspace = "f[1]", gaps_out = { top = gap.top, right = side, bottom = gap.bottom, left = side } })

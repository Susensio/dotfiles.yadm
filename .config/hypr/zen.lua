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

local function fit_zen()
  local gap = hl.get_config("general.gaps_out")
  for _, monitor in ipairs(hl.get_monitors()) do
    local width, height = monitor.width, monitor.height
    -- The mode is reported unrotated; odd transforms are quarter turns.
    if monitor.transform % 2 == 1 then width, height = height, width end
    height = height / monitor.scale - monitor.reserved.top - monitor.reserved.bottom - gap.top - gap.bottom
    local side = math.max(gap.left, math.floor((width / monitor.scale - height * zen_ratio) / 2))
    hl.workspace_rule({
      workspace = "f[1]m[" .. monitor.name .. "]",
      gaps_out = { top = gap.top, right = side, bottom = gap.bottom, left = side },
    })
  end
end

fit_zen()
hl.on("monitor.added", fit_zen)
-- A scale or rotation set in the monitor panel does not reload the config.
hl.on("monitor.layout_changed", fit_zen)
-- The bar reserves its height only once its layer is up.
hl.on("layer.opened", function(layer)
  if layer.namespace == "omarchy-bar" then
    hl.timer(fit_zen, { timeout = 500, type = "oneshot" })
  end
end)

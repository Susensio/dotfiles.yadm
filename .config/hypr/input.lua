-- Overrides on Omarchy's default/hypr/input.lua
hl.config({
  input = {
    -- Caps Lock is keyd's both-Shifts toggle; xkb must not also make Caps Multi_key.
    kb_options = "",
    -- Spanish on AltGr (á é í ó ú ñ ü ¿ ¡). AltGr is keyd's rightalt = oneshot(altgr);
    -- us(altgr-intl) relies on Right Alt as level3, so removing that binding breaks this.
    kb_layout = "us",
    kb_variant = "altgr-intl",
    touchpad = {
      natural_scroll = true,
      -- Right-click in the lower-right corner, besides with two fingers
      clickfinger_behavior = false,
      -- Omarchy damps touchpads to 0.4; 1.0 scrolls at the pad's own deltas.
      scroll_factor = 1.0,
    },
  },
})

-- MX Master 3; the name comes from `hyprctl devices`.
hl.device({ name = "logitech-mx-master-3-1", accel_profile = "flat", sensitivity = 0.8 })

-- Omarchy's touchpad gestures, changed: three fingers swipe workspaces following
-- the fingers (r prefix, empty ones included, as Omarchy does), and the terminal
-- pad (hypr/pads.lua) drags in on down and out on up. The Omarchy menu gesture is
-- gone. Omarchy's own gestures are off (omarchy_default_gestures in hyprland.lua);
-- see default/hypr/gestures.lua when it changes.
-- A short swipe is enough: Hyprland's defaults need half of 300 px, or a quick flick.
hl.config({ gestures = {
  workspace_swipe_use_r = true,
  workspace_swipe_distance = 200,
  workspace_swipe_cancel_ratio = 0.2,
  workspace_swipe_min_speed_to_force = 10,
} })
hl.gesture({ fingers = 3, direction = "horizontal", action = "workspace" })
hl.gesture({ fingers = 3, direction = "down", action = "special", workspace_name = "term", scale = 2 })
hl.gesture({ fingers = 3, direction = "up", action = "special", workspace_name = "term", scale = 2 })
hl.gesture({ fingers = 4, direction = "left", action = function() hl.dispatch(hl.dsp.window.move({ workspace = "r-1" })) end })
hl.gesture({ fingers = 4, direction = "right", action = function() hl.dispatch(hl.dsp.window.move({ workspace = "r+1" })) end })
hl.gesture({ fingers = 4, direction = "down", action = "fullscreen" })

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

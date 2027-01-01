-- Window rules and window-open behaviour.

-- wl-relabel identifies browser popups before mapping (docs/omarchy.md).
o.window("chromium-popup", { float = true, center = true, size = { 500, 650 } })

-- Resources is a panel over the workspace; 1040 fits its sidebar and every Apps column.
o.window("org\\.gnome\\.Resources", { float = true, center = true, size = { 1040, 720 } })

-- Chrome and its webapps scroll too fast at the raw base; 0.6 is the middle ground.
o.window("(google-chrome|chrome-.*)", { scroll_touchpad = 0.6 })

-- On workspace change, return the pointer to where it was, not mid-window.
hl.config({ cursor = { persistent_warps = true } })

-- New windows don't pull the pointer; re-focus so it follows (#5745).
hl.on("window.open", function(w)
  local active = hl.get_active_window()
  if active == w then
    hl.dispatch(hl.dsp.focus({ window = w }))
    -- Focus warps without re-sending pointer motion; re-issue it in place (ADR-0086).
    if not hl.get_config("cursor.no_warps") then
      local pos = hl.get_cursor_pos()
      hl.dispatch(hl.dsp.cursor.move({ x = pos.x, y = pos.y }))
    end
  end
end)

-- Omarchy tags native Steam games by the window's process. When X11 reuses a window's id, Hyprland can report the
-- process that had it before.
-- TODO: remove once Hyprland drops the old window in CXWM::handleCreate.
o.window("^Worms W\\.M\\.D$", { tag = "+game" })

-- wluma darkens bright pictures in games too, and has no exceptions: pause it while a fullscreen game has focus.
-- The file marks a pause made here, so one made by hand outlives the game.
local WLUMA_PAUSE = [[f=$XDG_RUNTIME_DIR/wluma-game
  wluma status --json | jq -e '.outputs | any(.paused | not)' && wluma pause --all && touch "$f"]]
local WLUMA_RESUME = [[f=$XDG_RUNTIME_DIR/wluma-game; [ -e "$f" ] && rm "$f" && wluma resume --all]]
local wluma_in_game, wluma_timer = false, nil

local function follow_game()
  local w = hl.get_active_window()
  local in_game = w ~= nil and o.has_tag(w, "game") and (w.fullscreen or 0) > 0
  if in_game ~= wluma_in_game then
    wluma_in_game = in_game
    hl.exec_cmd(in_game and WLUMA_PAUSE or WLUMA_RESUME)
  end
end

-- Once things settle: a game opens, gets its tag and goes fullscreen in separate events.
for _, event in ipairs({ "window.active", "window.fullscreen", "window.update_rules", "window.destroy", "config.reloaded" }) do
  hl.on(event, function()
    if wluma_timer then
      wluma_timer:set_enabled(false)
    end
    wluma_timer = hl.timer(follow_game, { timeout = 500, type = "oneshot" })
  end)
end

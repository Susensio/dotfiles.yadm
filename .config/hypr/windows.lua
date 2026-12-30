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

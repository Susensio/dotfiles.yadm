-- Named special workspaces ("pads"), declared once: key, label, window class,
-- and seed together. A pad with `move` also gets Shift on its key.

-- Hyprland's 0.2 dims too little for the covered workspace to read as behind.
hl.config({ decoration = { dim_special = 0.5 } })

-- Pads drop in from the top edge and retract to it.
hl.animation({ leaf = "specialWorkspaceIn", enabled = true, speed = 3, bezier = "easeOutQuint", style = "slide top" })
hl.animation({ leaf = "specialWorkspaceOut", enabled = true, speed = 2, bezier = "easeOutQuint", style = "slide bottom" })

-- Every special workspace shares one shape: the desktop gap scaled up, flush at
-- the top. A window rule's size would freeze at map time; gaps follow the monitor.
local gap = hl.get_config("general.gaps_out")
hl.workspace_rule({
  workspace = "s[true]",
  gaps_out = { top = 0, right = 10 * gap.right, bottom = 5 * gap.bottom, left = 10 * gap.left },
})

local PADS = {
  -- Replaces Omarchy's agent console on Super+grave: a plain terminal.
  { name = "term", key = "grave", label = "Terminal pad", move = true,
    seed = "foot" },

  { name = "whatsapp", key = "M", label = "WhatsApp pad",
    class = "zapfast", seed = "zapfast" },

  -- Same letter as WhatsApp, one modifier up: the two messengers pair. The
  -- primary's bind hides Telegram instead of opening WhatsApp over it.
  { name = "telegram", key = "M", alt = true, pair = "whatsapp", label = "Telegram pad",
    class = "org.telegram.desktop", seed = "Telegram" },

  { name = "spotify", key = "XF86AudioPlay", label = "Spotify pad",
    class = "spotifast", seed = "spotifast" },

  { name = "supersonic", key = "XF86AudioPlay", alt = true, pair = "spotify",
    label = "Supersonic pad", class = "io.github.supersonic-app.supersonic",
    seed = "supersonic-desktop" },

  -- No class: an agent opened from the menu stays where it was opened, and only
  -- this seed lands here, because the toggle has already focused the pad.
  { name = "agent", key = "A", label = "Agent pad",
    seed = "sh -c 'cd ~/.config && exec omarchy-agent --pick'" },
}

-- An alt pad names its primary in `pair`; the primary's toggle then hides
-- the alt when it is the showing special workspace, else toggles itself.
local partners = {}
for _, pad in ipairs(PADS) do
  if pad.pair then partners[pad.pair] = pad.name end
end

for _, pad in ipairs(PADS) do
  local workspace = "special:" .. pad.name

  local function toggle()
    local alt = partners[pad.name]
    -- get_active_workspace() stays on the regular workspace under a special,
    -- so ask each monitor which special it is showing.
    local showing_alt = false
    if alt then
      for _, monitor in ipairs(hl.get_monitors()) do
        local special = monitor.active_special_workspace
        if special and special.name == "special:" .. alt then showing_alt = true end
      end
    end
    hl.dispatch(hl.dsp.workspace.toggle_special(showing_alt and alt or pad.name))
  end

  o.bind((pad.alt and "SUPER + ALT + " or "SUPER + ") .. pad.key, pad.label, toggle)

  if pad.move then
    o.bind("SUPER + SHIFT + " .. pad.key, "Send window to " .. pad.label,
      hl.dsp.window.move({ workspace = workspace, follow = false }))
  end

  -- A pad created by moving a window onto it is not empty, and gets no seed.
  hl.on("workspace.created", function(ws)
    if ws and ws.name == workspace and ws.is_empty then
      hl.exec_cmd(pad.seed, { workspace = workspace .. " silent" })
    end
  end)

  if pad.class then
    o.window({ class = pad.class }, { workspace = workspace })
  end
end

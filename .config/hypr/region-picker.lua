-- Region picker keys, from Omarchy's bindings/utilities.lua (ADR-0055) with
-- Shift + Return for the whole screen. slurp opens one selection layer per
-- monitor: the binds are enabled from the first to the last one.

local selection_layers = 0
local selection_keys = {
  ["RETURN"] = "--take-window",
  ["SHIFT + RETURN"] = "--take-fullscreen",
  ["TAB"] = "--select-window next",
  ["CTRL + TAB"] = "--select-window prev",
  ["LEFT"] = "--select-window left",
  ["RIGHT"] = "--select-window right",
  ["UP"] = "--select-window up",
  ["DOWN"] = "--select-window down",
}
local selection_binds = {}

-- Unbinding the chord expires the handle; Hyprland 0.56 dereferences an expired
-- handle in every method but tostring().
local function alive(keybind)
  return keybind ~= nil and tostring(keybind) ~= "HL.Keybind(expired)"
end

hl.on("layer.opened", function(layer)
  if layer.namespace == "selection" then
    selection_layers = selection_layers + 1
    if selection_layers == 1 then
      for keys, mode in pairs(selection_keys) do
        if not alive(selection_binds[keys]) then
          selection_binds[keys] = hl.bind(keys, hl.dsp.exec_cmd("omarchy-capture-region " .. mode))
        end
        selection_binds[keys]:set_enabled(true)
      end
    end
  end
end)

hl.on("layer.closed", function(layer)
  if layer.namespace == "selection" and selection_layers > 0 then
    selection_layers = selection_layers - 1
    if selection_layers == 0 then
      -- Disabled, not unbound: unbind() removes every bind on the chord.
      for _, keybind in pairs(selection_binds) do
        if alive(keybind) then
          keybind:set_enabled(false)
        end
      end
    end
  end
end)

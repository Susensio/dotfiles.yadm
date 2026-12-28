-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Every binding lives in hypr/bindings.lua, which loads the Omarchy binding
-- files it keeps (docs/adr/0055).
omarchy_default_bindings = false

-- Every gesture lives in hypr/input.lua.
omarchy_default_gestures = false

-- Omarchy modules replaced here (docs/adr/0147). It has no flag for these;
-- marked as loaded, its own require skips them. Watched by ~/bin/maintenance.
for _, module in ipairs({
  "qconsole", -- hypr/pads.lua
}) do
  package.loaded["default.hypr." .. module] = true
end

-- Load Omarchy defaults. Its envs.lua puts its own bin first on PATH, hiding
-- ~/bin/overrides, so the session's PATH goes back after (omacom/omarchy#13351).
local session_path = os.getenv("PATH"):gsub("/usr/share/omarchy/bin:", "")
require("default.hypr.omarchy")
hl.env("PATH", session_path)

require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.windows")
require("hypr.zen")
require("hypr.pads")
require("hypr.autostart")

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Added by hyprmoncfg: its generated monitor rules load last, so nothing before this can override the applied layout.
-- hyprmoncfg trial off while the monitor panel is tried (ADR-0142):
-- do local path = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/hyprmoncfg-monitors.lua"; local file = io.open(path, "r"); if file then file:close(); dofile(path) end end

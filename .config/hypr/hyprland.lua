-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/

-- Omarchy's bootstrap keeps path setup out of this user config.
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")

-- Every binding lives in hypr/bindings.lua, which loads the Omarchy binding
-- files it keeps (docs/adr/0055).
omarchy_default_bindings = false

-- Load Omarchy defaults.
require("default.hypr.omarchy")

-- Put your personal overrides in these files. They're loaded after Omarchy's
-- defaults so package updates can improve the defaults without rewriting your
-- ~/.config/hypr files.
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.pads")
require("hypr.autostart")

-- wl-relabel identifies browser popups before mapping (docs/omarchy.md).
o.window("chromium-popup", { float = true, center = true })

-- Resources is a panel over the workspace; 1040 fits its sidebar and every Apps column.
o.window("org\\.gnome\\.Resources", { float = true, center = true, size = { 1040, 720 } })

-- Toggle config flags dynamically.
require("default.hypr.toggles")

-- Added by hyprmoncfg: its generated monitor rules load last, so nothing before this can override the applied layout.
do local path = (os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/hypr/hyprmoncfg-monitors.lua"; local file = io.open(path, "r"); if file then file:close(); dofile(path) end end

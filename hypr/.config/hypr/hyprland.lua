-- Learn how to configure Hyprland: https://wiki.hypr.land/Configuring/Start/
dofile((os.getenv("OMARCHY_PATH") or "/usr/share/omarchy") .. "/default/hypr/bootstrap.lua")
require("default.hypr.omarchy")
require("hypr.monitors")
require("hypr.input")
require("hypr.bindings")
require("hypr.looknfeel")
require("hypr.autostart")
require("default.hypr.toggles")

o.window(".*", { opacity = "1.0 1.0" })
o.window("steam", { workspace = "3 silent" })
o.window("discord", { workspace = "4 silent" })
o.window("t3code", { workspace = "5 silent" })
o.window("^valheim\\.x86_64$", { render_unfocused = true })
o.window({ initial_title = "^World of Warcraft$" }, { render_unfocused = true })
-- BEGIN io.github.fabiopbarbieri.classic-workspaces
do
  local path = os.getenv("HOME") .. "/.config/omarchy/plugins/io.github.fabiopbarbieri.classic-workspaces/hypr/classic-workspaces.lua"
  local file = io.open(path, "r")
  if file then file:close(); dofile(path) end
end
-- END io.github.fabiopbarbieri.classic-workspaces

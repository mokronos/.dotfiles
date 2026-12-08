local workspaces = require("hypr.workspaces")

-- Ghostty's config starts Herdr; xdg-terminal-exec would resolve to Foot.
local apps = {
  { command = "ghostty", role = "primary", slot = 1 },
  { command = "zen-browser", role = "primary", slot = 1 },
  { command = "obsidian", role = "primary", slot = 3 },
  { command = "/opt/teams-for-linux/teams-for-linux --ozone-platform=x11", role = "laptop", slot = 4 },
  { command = "t3code-nightly", role = "primary", slot = 5 },
}

local M = {}

function M.launch(index)
  local app = apps[index]
  local workspace = workspaces.workspace(app.role, app.slot) or app.slot
  hl.exec_cmd(app.command, { workspace = workspace .. " silent" })
end

function M.restore_zen()
  hl.exec_cmd(string.format(
    "python %s %d %d %d",
    o.shell_quote(os.getenv("HOME") .. "/.dotfiles/hypr/.config/hypr/startup-zen.py"),
    workspaces.workspace("primary", 1) or 1,
    workspaces.workspace("laptop", 2) or 2,
    workspaces.workspace("laptop", 4) or 4
  ))
end

for index in ipairs(apps) do
  o.exec_on_start(string.format(
    "sleep %.1f && hyprctl eval 'require(\"hypr.autostart\").launch(%d)'",
    2 + index * 0.6,
    index
  ))
end

o.exec_on_start([[sleep 2 && hyprctl eval 'require("hypr.autostart").restore_zen()']])

return M

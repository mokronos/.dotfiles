-- Ghostty's config starts Herdr; xdg-terminal-exec would resolve to Foot.
local apps = {
  { command = "ghostty", workspace = 1 },
  { command = "zen-browser", workspace = 1 },
  { command = "steam", workspace = 3 },
  { command = "discord", workspace = 4 },
  { command = os.getenv("HOME") .. "/.local/bin/t3code-nightly", workspace = 5 },
}

local M = {}

function M.launch(index)
  local app = apps[index]
  hl.exec_cmd(app.command, { workspace = require("hypr.workspaces").id(app.workspace) .. " silent" })
end

for index in ipairs(apps) do
  o.exec_on_start(string.format(
    "sleep %.1f && hyprctl eval 'require(\"hypr.autostart\").launch(%d)'",
    2 + index * 0.6,
    index
  ))
end

return M

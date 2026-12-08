-- Ghostty's config starts Herdr; xdg-terminal-exec would resolve to Foot.
local apps = {
  { command = "ghostty", slot = 1 },
  { command = "zen-browser", slot = 1 },
  { command = "steam", slot = 3 },
  { command = "discord", slot = 4 },
  { command = os.getenv("HOME") .. "/.local/bin/t3code-nightly", slot = 5 },
}

local M = {}

function M.launch(index)
  local app = apps[index]
  local monitor = hl.get_monitor("DP-1") or hl.get_active_monitor()
  local workspace = monitor and o.workspaces.workspace_id(monitor, app.slot) or app.slot
  hl.exec_cmd(app.command, { workspace = workspace .. " silent" })
end

for index in ipairs(apps) do
  o.exec_on_start(string.format(
    "sleep %.1f && hyprctl eval 'require(\"hypr.autostart\").launch(%d)'",
    2 + index * 0.6,
    index
  ))
end

return M

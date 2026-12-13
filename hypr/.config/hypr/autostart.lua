-- Ghostty's config starts Herdr; xdg-terminal-exec would resolve to Foot.
local apps = {
  { command = "ghostty", workspace = 1 },
  { command = "zen-browser", workspace = 1 },
  { command = "obsidian", workspace = 3 },
  { command = "/opt/teams-for-linux/teams-for-linux --ozone-platform=x11", workspace = 4 },
  { command = "t3code-nightly", workspace = 5 },
}

local M = {}

function M.launch(index)
  local app = apps[index]
  hl.exec_cmd(app.command, { workspace = app.workspace .. " silent" })
end

for index in ipairs(apps) do
  o.exec_on_start(string.format(
    "sleep %.1f && hyprctl eval 'require(\"hypr.autostart\").launch(%d)'",
    2 + index * 0.6,
    index
  ))
end

o.exec_on_start("sleep 2 && python " .. o.shell_quote(os.getenv("HOME") .. "/.dotfiles/hypr/.config/hypr/startup-zen.py") .. " 1 2 4")

return M

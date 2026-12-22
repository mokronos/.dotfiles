-- Which monitor each workspace belongs to.
--
-- On the i5 PC workspace 2 lives on the Samsung TV and all others on the ASUS,
-- whichever monitor has focus. Omarchy numbers workspaces per monitor in blocks
-- of ten, so this picks the right monitor's block for each number. Other PCs
-- keep plain numbers.
local M = {}

local MAIN = "Ancor Communications Inc VG248"
local TV = "Samsung Electric Company SAMSUNG"
local split = require("hypr.pc").is_i5_pc

local function starts_with(text, prefix)
  return (text or ""):sub(1, #prefix) == prefix
end

local function description_for(slot)
  return slot == 2 and TV or MAIN
end

-- Omarchy's saved block for a monitor. Read from its file because window rules
-- load before the monitors are known.
local function block_of(description)
  local paths = require("default.hypr.paths")
  local file = io.open(paths.state_home .. "/omarchy/monitors/workspaces", "r")
  if not file then return 0 end
  local found = 0
  for line in file:lines() do
    local block, identity = line:match("^(%d+)\t[^\t]*\t(.+)$")
    if block and starts_with(identity, description) then found = tonumber(block) end
  end
  file:close()
  return found
end

-- The number Hyprland uses for a workspace.
function M.id(slot)
  if not split then return slot end
  return block_of(description_for(slot)) * 10 + slot
end

-- Connector of the workspace's monitor, or nil when it isn't plugged in.
local function connector(slot)
  for _, monitor in ipairs(hl.get_monitors()) do
    if starts_with(monitor.description, description_for(slot)) then return monitor.name end
  end
end

local function action(fn, expression)
  o.bind_expressions[fn] = "require(\"hypr.workspaces\")." .. expression
  return fn
end

function M.focus(slot)
  return action(function() o.workspaces.focus(slot, connector(slot))() end, "focus(" .. slot .. ")")
end

function M.move_window(slot, follow)
  return action(function()
    local window = hl.get_active_window()
    if not window then return end
    if not connector(slot) then return o.workspaces.move_window(slot, follow)() end
    hl.dispatch(hl.dsp.window.move({
      workspace = tostring(M.id(slot)), follow = follow ~= false, window = "address:" .. window.address,
    }))
  end, "move_window(" .. slot .. (follow == false and ", false" or "") .. ")")
end

-- Show 2 on the TV and 1 on the main monitor, ending on the main one.
function M.initial()
  if connector(2) then M.focus(2)() end
  M.focus(1)()
end

if split then
  for slot = 1, 10 do
    local key = "code:" .. (slot + 9)
    o.rebind("SUPER + " .. key, "Switch to workspace " .. slot, M.focus(slot))
    o.rebind("SUPER + SHIFT + " .. key, "Move window to workspace " .. slot, M.move_window(slot))
    o.rebind("SUPER + SHIFT + ALT + " .. key, "Move window silently to workspace " .. slot, M.move_window(slot, false))
  end
  o.exec_on_start("sleep 1.5 && hyprctl eval 'require(\"hypr.workspaces\").initial()'")
end

return M

-- Mainboard name, for the few settings that differ between PCs.
local file = io.open("/sys/class/dmi/id/board_name", "r")
local board = file and file:read("l") or ""
if file then file:close() end

return { is_i5_pc = board == "P55A-UD4" }

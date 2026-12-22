-- One file for every PC. Monitors are matched by description (make and
-- model) instead of port, so rules for monitors that aren't plugged in do nothing.
-- List descriptions with: hyprctl monitors all
-- Choices made in Omarchy's display panel are saved per PC and win over this file.
hl.env("GDK_SCALE", "1")

-- i5-750 PC: Samsung TV/monitor on the left, 144 Hz ASUS on the right.
hl.monitor({ output = "desc:Samsung Electric Company SAMSUNG", mode = "1920x1080@60", position = "0x0", scale = 1 })
hl.monitor({ output = "desc:Ancor Communications Inc VG248", mode = "1920x1080@144", position = "1920x0", scale = 1 })

-- Main desktop. These still use ports; replace them with desc: rules when on that
-- PC. Until then the check below keeps them (above all the disabled HDMI
-- port) away from other PCs.
if not require("hypr.pc").is_i5_pc then
  hl.monitor({ output = "DP-1", mode = "3840x2160@60", position = "0x0", scale = 1.6 })
  hl.monitor({ output = "DP-2", mode = "2560x1440@144", position = "auto", scale = 1 })
  hl.monitor({ output = "HDMI-A-1", disabled = true })

  hl.workspace_rule({ workspace = "1", monitor = "DP-1", default = true })
  hl.workspace_rule({ workspace = "2", monitor = "DP-2", default = true })
  hl.workspace_rule({ workspace = "3", monitor = "DP-1" })
  hl.workspace_rule({ workspace = "4", monitor = "DP-1" })
  hl.workspace_rule({ workspace = "5", monitor = "DP-1" })
end

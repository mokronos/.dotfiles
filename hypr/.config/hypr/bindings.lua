if not o.cmd_missing("wayvncctl") then
  o.bind("Page_Up", "Switch VNC to the next monitor", "wayvncctl output-cycle")
end

-- SUPER+SHIFT+SPACE is a Quattro bar toggle by default; use it for workspace swapping instead.
hl.unbind("SUPER + SHIFT + SPACE")
hl.unbind("SUPER + L")
o.bind("SUPER + SHIFT + SPACE", "Swap workspaces between monitors", hl.dsp.workspace.swap_monitors({ monitor1 = "current", monitor2 = "+1" }))
o.bind("SUPER + H", "Move workspace to left monitor", hl.dsp.workspace.move({ monitor = "l" }))
o.bind("SUPER + L", "Move workspace to right monitor", hl.dsp.workspace.move({ monitor = "r" }))
-- Hex needs AVX2, which the i5 PC lacks. There Alt + Space stays on Omarchy's
-- dictation toggle, which runs Superwhisper.
if not require("hypr.pc").is_i5_pc then
  o.rebind("ALT + SPACE", "Hex dictation", hl.dsp.global("anomaly.hex:dictation"))
end

o.rebind("SUPER + G", "Switch keyboard layout", "hyprctl switchxkblayout all next")
hl.unbind("ALT + Alt_R")

-- Dictation keys from before Alt + Space and Right Alt became the defaults.
-- Remove these lines to give the keys back to applications.
if o.dictation_installed and o.dictation_installed() then
  o.rebind("SUPER + CTRL + X", "Toggle dictation", "omarchy-dictation toggle")
  o.bind_hold("F9", "Start dictation (push-to-talk)", "omarchy-dictation start", "Stop dictation (push-to-talk)", "omarchy-dictation stop")
end

-- The main PC already swaps Caps Lock and Escape outside Hyprland; swapping here too would undo it.
local kb_options = "shift:both_capslock_cancel"
if require("hypr.pc").is_i5_pc then
  kb_options = "caps:swapescape," .. kb_options
end

hl.config({
  input = {
    kb_layout = "us,de",
    kb_options = kb_options,
    repeat_rate = 40,
    repeat_delay = 600,
    numlock_by_default = true,
    accel_profile = "flat",
    touchpad = { scroll_factor = 0.4 },
  },
})

o.window("(Alacritty|kitty|foot)", { scroll_touchpad = 1.5 })
o.window("com.mitchellh.ghostty", { scroll_touchpad = 0.2 })

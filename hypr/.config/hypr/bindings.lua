-- SUPER+SHIFT+SPACE is a Quattro bar toggle by default; use it for workspace swapping instead.
hl.unbind("SUPER + SHIFT + SPACE")
hl.unbind("SUPER + L")
local function swap_workspaces_with_next_monitor()
  local from = hl.get_active_monitor()
  local to = hl.get_monitor("+1")
  if not from or not to or from.name == to.name then
    return
  end

  local a = from.active_workspace
  local b = to.active_workspace
  if not a or not b or a.special or b.special or a.id < 1 or b.id < 1 then
    return
  end

  local a_id, b_id = a.id, b.id
  local scratch = a_id + b_id + 1000
  hl.dispatch(hl.dsp.workspace.swap_monitors({ monitor1 = from.name, monitor2 = to.name }))
  hl.dispatch(hl.dsp.workspace.change_id({ workspace = tostring(a_id), id = scratch }))
  hl.dispatch(hl.dsp.workspace.change_id({ workspace = tostring(b_id), id = a_id }))
  hl.dispatch(hl.dsp.workspace.change_id({ workspace = tostring(scratch), id = b_id }))
end

o.bind("SUPER + SHIFT + SPACE", "Swap workspaces between monitors", swap_workspaces_with_next_monitor)
o.bind("SUPER + H", "Move workspace to left monitor", o.workspaces.move_to_monitor("l"))
o.bind("SUPER + L", "Move workspace to right monitor", o.workspaces.move_to_monitor("r"))
o.rebind("ALT + SPACE", "Hex dictation", hl.dsp.global("anomaly.hex:dictation"))


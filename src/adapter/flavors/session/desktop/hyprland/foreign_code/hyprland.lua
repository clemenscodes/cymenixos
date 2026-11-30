hl.config({
  ["binds"] = {
    ["allow_workspace_cycles"] = true
  },
  ["decoration"] = {
    ["blur"] = {
      ["brightness"] = 0.9,
      ["contrast"] = 0.9,
      ["enabled"] = true,
      ["noise"] = 0.02,
      ["passes"] = 2,
      ["size"] = 4,
      ["special"] = false,
      ["vibrancy"] = 0.2,
      ["vibrancy_darkness"] = 0.1
    },
    ["rounding"] = 4
  },
  ["ecosystem"] = {
    ["no_update_news"] = true
  },
  ["general"] = {
    ["border_size"] = 2,
    ["gaps_in"] = 6,
    ["gaps_out"] = 12,
    ["layout"] = "master"
  },
  ["input"] = {
@pointer_acceleration@    ["follow_mouse"] = 0,
    ["kb_layout"] = @keyboard_layout@,
    ["kb_options"] = @keyboard_options@,
    ["kb_variant"] = @keyboard_variant@,
@keyboard_repetition@@pointer_scrolling@    ["sensitivity"] = 0,
    ["touchpad"] = {
@touchpad_scrolling@    }
  },
  ["misc"] = {
    ["disable_hyprland_logo"] = true,
    ["disable_splash_rendering"] = true,
    ["enable_swallow"] = true
  }
})

@colors@
hl.on("hyprland.start", function()
  hl.exec_cmd("@dbus@/bin/dbus-update-activation-environment DISPLAY HYPRLAND_INSTANCE_SIGNATURE WAYLAND_DISPLAY XDG_CURRENT_DESKTOP XDG_SESSION_TYPE && @graphical_session_program@")
end)

-- Wake the display from NightLight's display off on any key or mouse movement
hl.config({ misc = { key_press_enables_dpms = true, mouse_move_enables_dpms = true } })

local mod = "SUPER"

-- Environment
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")

-- Monitors (custom rules first, catch-all last: highrr, auto-position, 1x scale)
hl.monitor({ output = "", mode = "highrr", position = "auto", scale = 1 })

-- Startup
hl.on("hyprland.start", function()
@start_commands@
end)

-- Window rules
@window_rules@

-- Passthru submap: forwards $mod to the focused window (e.g. for VMs, remote desktops)
hl.define_submap("passthru", "reset", function()
  hl.bind(mod .. " + SHIFT + Q", hl.dsp.submap("reset"))
end)

-- Core binds
hl.bind(mod .. " + F",       hl.dsp.window.fullscreen())
hl.bind(mod .. " + Q",       hl.dsp.window.close())
hl.bind(mod .. " + C",       hl.dsp.exec_cmd("hyprctl reload"))
hl.bind(mod .. " + W",       hl.dsp.exec_cmd("$BROWSER"))
hl.bind(mod .. " + SHIFT + C", hl.dsp.exit())
hl.bind(mod .. " + SHIFT + F", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mod .. " + SHIFT + W", hl.dsp.exec_cmd("@random_wallpaper@"))
hl.bind(mod .. " + SHIFT + Q", hl.dsp.submap("passthru"))
hl.bind(mod .. " + SPACE",   hl.dsp.layout("swapwithmaster"))

-- Workspace navigation (loop for 1–9, manual for 10)
for i = 1, 9 do
  hl.bind(mod .. " + " .. i,       hl.dsp.focus({ workspace = i }))
  hl.bind(mod .. " + SHIFT + " .. i, hl.dsp.window.move({ workspace = i }))
end
hl.bind(mod .. " + 0",           hl.dsp.focus({ workspace = 10 }))
hl.bind(mod .. " + SHIFT + 0",     hl.dsp.window.move({ workspace = 10 }))
hl.bind(mod .. " + SHIFT + LEFT",  hl.dsp.window.move({ workspace = "e-1" }))
hl.bind(mod .. " + SHIFT + RIGHT", hl.dsp.window.move({ workspace = "e+1" }))
hl.bind(mod .. " + LEFT",  hl.dsp.focus({ workspace = "e-1" }), { repeating = true })
hl.bind(mod .. " + RIGHT", hl.dsp.focus({ workspace = "e+1" }), { repeating = true })
hl.bind(mod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mod .. " + mouse_up",   hl.dsp.focus({ workspace = "e-1" }))

-- Focus movement (vim keys, repeating)
hl.bind(mod .. " + H", hl.dsp.focus({ direction = "left" }),  { repeating = true })
hl.bind(mod .. " + L", hl.dsp.focus({ direction = "right" }), { repeating = true })
hl.bind(mod .. " + K", hl.dsp.focus({ direction = "up" }),    { repeating = true })
hl.bind(mod .. " + J", hl.dsp.focus({ direction = "down" }),  { repeating = true })

-- Move windows in tiling (repeating)
hl.bind(mod .. " + ALT + H", hl.dsp.window.move({ direction = "left" }),  { repeating = true })
hl.bind(mod .. " + ALT + L", hl.dsp.window.move({ direction = "right" }), { repeating = true })
hl.bind(mod .. " + ALT + K", hl.dsp.window.move({ direction = "up" }),    { repeating = true })
hl.bind(mod .. " + ALT + J", hl.dsp.window.move({ direction = "down" }),  { repeating = true })

-- Resize active window (repeating)
hl.bind(mod .. " + SHIFT + L", hl.dsp.window.resize({ x = 10,  y = 0,   relative = true }), { repeating = true })
hl.bind(mod .. " + SHIFT + H", hl.dsp.window.resize({ x = -10, y = 0,   relative = true }), { repeating = true })
hl.bind(mod .. " + SHIFT + K", hl.dsp.window.resize({ x = 0,   y = -10, relative = true }), { repeating = true })
hl.bind(mod .. " + SHIFT + J", hl.dsp.window.resize({ x = 0,   y = 10,  relative = true }), { repeating = true })

-- Mouse: drag/resize with Alt+click
hl.bind("ALT + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind("ALT + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Magic special workspace on ` (backtick); $mod+P is now free for music
hl.bind(mod .. " + grave", function()
  hl.dispatch(hl.dsp.workspace.toggle_special("magic"))
  hl.dispatch(hl.dsp.window.move({ workspace = "+0" }))
  hl.dispatch(hl.dsp.workspace.toggle_special("magic"))
  hl.dispatch(hl.dsp.window.move({ workspace = "special:magic" }))
  hl.dispatch(hl.dsp.workspace.toggle_special("magic"))
end)

-- Application binds
@key_bindings@

hl.config({
  ["input"] = {
@pointer_acceleration@@keyboard@@keyboard_repetition@@pointer_scrolling@    ["touchpad"] = {
@touchpad_scrolling@    }
  }
})
@configuration@

@colors@
hl.on("hyprland.start", function()
  hl.exec_cmd("@graphical_session_program@")
end)

hl.config({ debug = { disable_time = false } })

-- Environment
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")

-- Monitors (stated rules first, the rule for every other output last)
@monitors@

-- Startup
hl.on("hyprland.start", function()
@start_commands@
end)

-- Window rules
@window_rules@

-- Chords of the compositor
@chords@

-- Application binds
@key_bindings@

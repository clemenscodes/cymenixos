# Hyprland

- `monitorToLua` converts `OUTPUT, MODE, POSITION, SCALE[, mirror, TARGET]` to a call of `hl.monitor`.
  Stated monitors come first, and the last rule covers every other one.
- `settings.config` becomes `hl.config({...})` in the generated `hyprland.lua`.
- The passthru submap forwards the modifier to the focused window, for virtual machines and remote
  desktops.
- The graphical client of Mullvad starts minimized and without notifications. It writes
  `gui_settings.json` itself, so the activation changes only these keys.
- The portal of Hyprland answers screencasts, and the one of GTK the choice of files.
- `lidhandle` uses the native mode of the panel, because a fixed one fails on other laptops.

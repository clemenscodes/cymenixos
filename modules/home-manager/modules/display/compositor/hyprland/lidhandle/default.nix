{pkgs, ...}:
pkgs.writeShellScriptBin "lidhandle" ''
  state=$1
  count_monitors=$(${pkgs.hyprland}/bin/hyprctl monitors | grep -c '^Monitor')
  if [ "$state" == "on" ]; then
    if [ "$count_monitors" = 1 ]; then
      ${pkgs.hyprlock}/bin/hyprlock
    else
      ${pkgs.hyprland}/bin/hyprctl eval 'hl.monitor({ output = "eDP-1", disabled = true })'
    fi
  else
    # The native mode of whatever panel this laptop has; a fixed 1920x1200 (one laptop's panel)
    # put a 1920x1080 panel into a mode it does not have after opening the lid.
    ${pkgs.hyprland}/bin/hyprctl eval 'hl.monitor({ output = "eDP-1", mode = "preferred", position = "0x0", scale = 1 })'
  fi
''

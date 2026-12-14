# Hyprland

The adapter `hyprland` of the port `flavors.(flavor).display.sessions.(session)`: Hyprland and its X
server for legacy programs as programs of its realization in the channel `root` of the interface
linux. Its file
`/usr/share/wayland-sessions/hyprland.desktop` is the only session the greeter lists. The package brings two of its own,
which the root never receives, since `session_free_package` beside it drops them: one starts `start-hyprland` from the store and passes the
wrapper by, and the other starts Hyprland through `uwsm`, which needs systemd, so a greeter that
offered it would end in a black screen. The session starts `start-hyprland`, the watchdog of Hyprland that restarts it in its safe mode after a crash, with the program `Hyprland` below `/usr/bin` as the Hyprland it runs, and without nixGL, which no system of CymenixOS needs.
The session runs on the bus and the runtime directory of the account, which the port
`flavors.(flavor).session.account_services` provides. The session knows no lock of the screen: the
lock is a role of its own, `flavors.(flavor).session.desktop.lock.screen`, whose adapter installs
its program and offers its own service of the authentication.

Its interface offers its `start`, its `command`, the start of `start-hyprland` above, and it offers
`hyprland.desktop`, the desktop entry of its session, beside that command in the channel
`applications` of the interface linux, so a display manager starts it by either. Its setting
`command` replaces that start in both, the line `Exec` of the file and the interface. Its
`portal`, `xdg-desktop-portal-hyprland` by default, is the backend `hyprland` it offers in the
channel `portals` of the interface linux, for the desktop `hyprland`, so the frontend asks it
first under Hyprland; without one, it offers none.

`/usr/bin/Hyprland` is the wrapper of the platform with `cap_sys_nice`, which hands the
capability to Hyprland and restores the variables of `/etc/environment`.

The X server of the session, Xwayland, creates its socket below `/tmp/.X11-unix`, and every program
of X11 that manages its session below `/tmp/.ICE-unix`. The adapter offers both in the
channel `root` as directories of root with the mode `1777`, so the first X server of an account finds the
directory of the sockets owned by root instead of creating it as that account, and a flavor without
an X server has neither.

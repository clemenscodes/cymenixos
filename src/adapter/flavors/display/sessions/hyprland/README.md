# Hyprland

The adapter `hyprland` of the port `flavors.(flavor).display.sessions.(session)`: Hyprland and its X
server for legacy programs as programs of the hierarchy. Its file
`/usr/share/wayland-sessions/hyprland.desktop` is the only session the greeter lists. The package brings two of its own,
which the hierarchy never receives: one starts `start-hyprland` from the store and passes the
wrapper by, and the other starts Hyprland through `uwsm`, which needs systemd, so a greeter that
offered it would end in a black screen. The session starts `start-hyprland`, the watchdog of Hyprland that restarts it in its safe mode after a crash, with the program `Hyprland` below `/usr/bin` as the Hyprland it runs, and without nixGL, which no system of CymenixOS needs.
The session runs on the bus and the runtime directory of the account, which the port
`flavors.(flavor).session.account_services` provides. The session knows no lock of the screen: the
lock is a role of its own, `flavors.(flavor).session.desktop.lock.screen`, whose adapter installs
its program and contributes its own service of the authentication.

Its interface offers its `start`: `hyprland.desktop`, the `desktop_entry` of its session, and its
`command`, the start of `start-hyprland` above, so a display manager starts it by either. Its
`portal`, `xdg-desktop-portal-hyprland` by default, is the backend `hyprland` it contributes to
the portals of its flavor, `flavors.(flavor).display.portals`, for the desktop `hyprland`, so the
frontend asks it first under Hyprland; without one, it contributes none.

`/usr/bin/Hyprland` is the wrapper of the platform with `cap_sys_nice`, which hands the
capability to Hyprland and restores the variables of `/etc/environment`.

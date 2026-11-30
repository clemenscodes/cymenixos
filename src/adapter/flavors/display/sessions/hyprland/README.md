# Hyprland

The adapter `hyprland` of the port `flavors.(flavor).display.sessions.(session)`: Hyprland and its
X server for legacy programs as programs of the hierarchy. Its file
`/usr/share/wayland-sessions/hyprland.desktop` is the session the greeter lists, and its program
`Hyprland` starts below `/usr/bin`. The session runs on the bus and the runtime directory of the
account, which the port `flavors.(flavor).session.account_services` provides. Its `screen_lock`,
`hyprlock` by default, is a program of the hierarchy and a service of the authentication of its
own name, so it unlocks with the password and every method of authentication that names it. No
other screen lock has a service of the authentication.

`/usr/bin/Hyprland` is the wrapper of the platform with `cap_sys_nice`, which hands the
capability to Hyprland and restores the variables of `/etc/environment`.

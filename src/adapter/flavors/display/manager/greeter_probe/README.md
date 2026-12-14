# Greeter probe

The family `greeter_probe`: what every adapter of the port `flavors.(flavor).display.manager`
offers the check of a machine in the channel `probes` of the interface `linux`. Its `probe` takes
the `sessions` of the display manager and yields the probe `greeter_session`, whose program
passes where `/usr/share/wayland-sessions` contains the desktop entry of every declared session and no
other, so the greeter lists the declared sessions alone. Every adapter reads it from
`cymenixos.tree.families."flavors/display/manager/greeter_probe"`.

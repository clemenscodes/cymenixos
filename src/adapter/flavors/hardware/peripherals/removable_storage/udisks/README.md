# Udisks

The adapter `udisks` of the port `flavors.(flavor).hardware.peripherals.removable_storage`. It runs
the daemon `udisksd` as the service `udisks`, which starts only once the system bus runs, since the
daemon ends where it finds no bus, gives the message bus its policy, gives the
authorization its actions, and gives the device manager its rules. It realizes the actions of the
resource `removable_storage` for the authorization by the actions of udisks: `mount` by
`org.freedesktop.udisks2.filesystem-mount` and `encrypted-unlock`, `unmount` by
`filesystem-unmount-others` and `eject-media`, and `format` by `modify-device`, so the adapter of
the authorization knows no action of udisks itself. Its tools, such as
`udisksctl`, appear below `/usr/bin`. The adapter creates the state directories of the daemon
while the machine activates and places the configuration of its package at
`/etc/udisks2/udisks2.conf`, where the daemon looks for it.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `services`, `bus`, `devices`, `authorization` and `root` of
that interface, each a list of values in the structure of its channel.

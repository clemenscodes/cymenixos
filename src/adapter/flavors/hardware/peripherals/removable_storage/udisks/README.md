# Udisks

The adapter `udisks` of the port `flavors.(flavor).hardware.peripherals.removable_storage`. It runs
the daemon `udisksd` as the service `udisks`, which starts only once the system bus runs, since the
daemon ends where it finds no bus, gives the message bus its policy, gives the
authorization its actions, and gives the device manager its rules. Its tools, such as
`udisksctl`, appear below `/usr/bin`. The adapter creates the state directories of the daemon
while the machine activates and places the configuration of its package at
`/etc/udisks2/udisks2.conf`, where the daemon looks for it.

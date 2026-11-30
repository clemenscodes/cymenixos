# Udisks

The adapter `udisks` of the port `flavors.(flavor).hardware.peripherals.removable_storage`. It runs
the daemon `udisksd` as the service `udisks`, gives the message bus its policy, gives the
authorization its actions, and gives the device manager its rules. Its tools, such as
`udisksctl`, appear below `/usr/bin`. The adapter creates the state directories of the daemon
while the machine activates.

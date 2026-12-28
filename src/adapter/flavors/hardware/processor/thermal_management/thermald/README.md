# Thermald

The adapter `thermald` of the port `flavors.(flavor).hardware.processor.thermal_management`. It
runs the daemon of Intel that retains the processor cool as the service `thermald`, which starts
only once the system bus runs, since the daemon takes its name on the bus at its start and loses
it where the bus is not there yet, and it gives the message bus the policy of the daemon.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `services`, `bus` and `root` of that interface, each a list
of values in the structure of its channel.

In a machine that QEMU emulates it offers its removal in the channel `emulation`, since thermald refuses the processor of a host that QEMU passes on.

# Kernel configuration

What every adapter of the port `flavors.(flavor).startup.kernel` offers in the channel `root` of
its flavor, whatever kernel it starts: its tree of modules as a program of the generation, so kmod
finds it at `/usr/lib/modules`, `/etc/modprobe.d/machine.conf` with the text `configuration` of the
modules its adapter states, every line of `modules.configuration` of every value of the channel
`drivers`, and a line `blacklist` for every module of the `refusals` its adapter states and of
every such value, `/etc/sysctl.d/machine.conf` with the `tunables` of the port and of every such
value, which an invocation of `sysctl` in the phase `transition` loads at every transition, and an
invocation of `modprobe` in the phase `start`, which loads every module of the `start` its adapter
states and of every such value once the machine started. Its necessity is `none`: the initramfs has
loaded every module the root needs, so a driver that does not load, such as one of nvidia, is
reported, `modprobe` loads the others, and the machine starts. It is a function of the packages and
`process` of the core, then of the node, the `module_settings` of its adapter, the structure
`modules` of the kernel structures of the platform, the `driver_values` the adapter reads from the
channel `drivers` and the tree of modules, and returns the value of the channel `root` of the
interface `linux` that the adapter of the kernel offers.

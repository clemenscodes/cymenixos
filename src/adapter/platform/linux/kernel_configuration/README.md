# Kernel configuration

What every adapter of the port `flavors.(flavor).startup.kernel` contributes to the hierarchy of
its flavor, whatever kernel it starts: its tree of modules as a program of the generation, so kmod
finds it at `/usr/lib/modules`, `/etc/modprobe.d/machine.conf` with the text `modules.configuration`
of the port, every line of `modules.configuration` of every contributor, and a line `blacklist` for
every module of `modules.refusals` of the port and of every contributor, `/etc/sysctl.d/machine.conf`
with the `tunables` of the port and of every contributor, which every transition loads, and the step
`kernel_modules`, which loads every module of `modules.start` of the port and of every contributor
once the machine started. It is a function of the packages and `process` of the
core, then of the node, the contributions, the function `values` of the core and the tree of
modules, and returns the contribution to the hierarchy.

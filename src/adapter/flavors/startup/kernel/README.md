# Kernel

The port `flavors.(flavor).startup.kernel`: the kernel of a flavor. Its settings are what every
kernel of the flavor realizes the same way, whichever adapter builds it: its `parameters`, its
`tunables`, each a name and its value, and its `firmware_entry`, false by default, which states that the firmware starts the
kernel of the flavor itself, through an entry of its own, beside the menu of the bootloader, so no
program but the kernel authenticates the start: every adapter hands the name of its flavor to the
bootloader as one of its `firmware_entries` then. A switch of the adapter retains them. The modules of a
kernel are knowledge of its system, so the port states none: every adapter of Linux states them in
its own setting `modules`, the structure `modules` of `cymenixos.linux.structures.kernel`, and
offers the tree of its modules in the channel `kernel` of the interface `linux`, which the
initramfs reads. It receives the parameters and the tunables other adapters offer, and its
interface states its image and its parameters.

Its interface states `interface`, the interface of the system every program of its flavor is built
for, a text its adapter sets, and the port states the marker `startup.kernel`. Every adapter of
any port that depends on that interface states the interfaces it supports in `kernel_interfaces`,
and the assembly reports every selected adapter whose list lacks the interface of the kernel of its
flavor, or of any flavor where the adapter is no adapter of a flavor.

# Linux firmware

The adapter `linux_firmware` of the port `flavors.(flavor).hardware.firmware.devices`: the
firmware files of the drivers of the kernel in its `packages`, `linux-firmware` by default, as
programs of the root, so they appear below `/usr/lib/firmware`, which `/lib/firmware`
reaches, where the kernel looks for them, and to the initramfs as its `firmware`, of which the
initramfs contains what its own modules name, such as the firmware of a network card. A machine names further packages there, such as the
firmware of a sound card or the regulatory database of its wireless.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `root` and `early` of that interface, each a list of values
in the structure of its channel.

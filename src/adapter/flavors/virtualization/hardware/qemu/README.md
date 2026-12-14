# QEMU

The adapter `qemu` of the port `flavors.(flavor).virtualization.hardware`: a virtual machine with
its disks on virtio, its optical drive on the controller of IDE of its board, whose module
`ata_piix` the device manager loads as the controller appears, and its `consoles`, every one a
parameter `console=` of the kernel in their order, the first serial port alone by default. The
kernel writes its messages to every console, and `/dev/console`, where the plans of the machine
write, is the last one, so a machine in a window that names `tty0` after the serial port shows
everything on its screen, and the serial port the messages of the kernel. It offers those modules in
the channel `early` and those parameters in the channel `drivers` of the interface `linux`.

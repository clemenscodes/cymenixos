# Devices

The port `flavors.(flavor).hardware.firmware.devices`: the firmware files that the drivers of the
kernel load for their devices, such as the firmware of a wireless card or of a sound card.

Its node selects a list of adapters, side by side, since the firmware of one source never retains
the firmware of another from the kernel, such as the firmware of the kernel beside that of a maker.

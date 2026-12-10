# Hardware

The port `flavors.(flavor).virtualization.hardware`, an `Option`: the hardware of a hypervisor a
flavor runs on, such as the virtual devices of QEMU, and the modules and parameters its kernel needs
for them. Its node selects a list of adapters, each an emulator, side by side, so one flavor runs
on the devices of QEMU as well as on those of another emulator.

# Libreboot board

The adapter `libreboot_board` of the port `system.hardware.model`: the model of the installer and
of the target of the gate of Libreboot, a board with the chipset ICH9, a disk on its controller of
AHCI, a USB stick behind a controller of xHCI and a keyboard on PS/2, as the tree of a real machine
brings the adapter of its own model. It offers `xhci_pci`, `usb_storage`, `uas`, `sd_mod`,
`ahci`, and `i8042` and `atkbd` for its keyboard, in `modules.demand` of the channel `early`, which the initramfs of every
flavor reads, so the device manager of the initramfs loads each once its device appears.

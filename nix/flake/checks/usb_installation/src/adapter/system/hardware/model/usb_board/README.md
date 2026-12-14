# USB board

The adapter `usb_board` of the port `system.hardware.model`: the model of the installer and of the
target of the gate of USB, a board with a controller of xHCI for its USB stick and a controller of
NVMe for its disk, as the tree of a real machine brings the adapter of its own model. It offers
`xhci_pci`, `usb_storage`, `uas`, `sd_mod`, `nvme`, and `i8042` and `atkbd` for its keyboard, in
`modules.demand` of the channel `early`, which the initramfs of every flavor reads, so the device
manager of the initramfs loads each once its device appears and the initramfs finds the disk of the
root on the stick or on the disk of NVMe.

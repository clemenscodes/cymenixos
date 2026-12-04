# NVMe board

The adapter `nvme_board` of the port `system.hardware.model`: the model of the target of the gate
of NVMe, a board whose disk hangs on a controller of NVMe, as the tree of a real machine brings
the adapter of its own model. It contributes `nvme` to `modules.demand` of the initramfs of every
flavor, so the device manager of the initramfs loads it once the controller appears and the
initramfs finds the disk of the root.

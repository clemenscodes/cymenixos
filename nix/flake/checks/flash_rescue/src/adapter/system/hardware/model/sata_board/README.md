# SATA board

The adapter `sata_board` of the port `system.hardware.model`: the model of the machine of the gates
of the flash, a board whose disk is on SATA through AHCI, which the GRUB of the flash reads, as a
ThinkPad has it. It contributes the modules `ahci` and `sd_mod` to `modules.demand` of the
initramfs of every flavor, so the initramfs finds the root on that disk.

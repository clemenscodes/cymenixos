# GRUB hybrid boot

Boots one disk of a machine in QEMU twice, whose pool has the firmware `hybrid` and whose
bootloader is `grub_efi`: the pool adds the BIOS boot partition and the EFI system partition, and
the adapter `image` of its disks writes the core of GRUB for the BIOS into the first and GRUB for
UEFI onto the second, both reading the menu from the root. The first boot starts the disk through
the BIOS of QEMU, the second through OVMF. The gate fails unless the console shows the login prompt
within 20 seconds from the start of QEMU in each boot.

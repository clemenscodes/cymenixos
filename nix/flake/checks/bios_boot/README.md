# BIOS boot

Boots a machine in QEMU whose firmware is `bios` and whose bootloader is `grub_bios`, with no
payload in between: the BIOS of QEMU starts the boot sector of the disk, which the adapter `image`
of its disks writes with the installation of the bootloader, GRUB reads its core image from the
partition of the purpose `boot_code` and its menu from the root, and starts the console flavor.
The gate fails unless the console shows the login prompt within 20 seconds from the start of
QEMU.

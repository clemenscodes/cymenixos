# UEFI boot

Boots a machine in QEMU whose firmware is `uefi` and whose bootloader is `grub_efi`: the firmware
`uefi` of its pool adds the EFI system partition, the adapter `image` of its disks writes FAT32 onto
it with GRUB at `EFI/BOOT/BOOTX64.EFI`, OVMF starts that program from the disk, and GRUB reads its
menu from the root and starts the console flavor, which mounts the EFI system partition at `/efi`.
The gate fails unless the console shows the login prompt within 20 seconds from the start of QEMU.

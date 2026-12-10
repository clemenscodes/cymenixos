# GRUB for UEFI

The adapter `grub_efi` of the port `system.startup.bootloader`: GRUB for a firmware that starts a
program from the EFI system partition, as UEFI does. It depends on the platform of the firmware and
refuses a firmware that starts anything else. Its menu, its settings and its steps are those of the
menu of GRUB of the platform, `platform.grub_menu`, which every GRUB shares, so it reads the boot
files of ext4, btrfs, vfat and squashfs below `/boot`, never from the EFI system partition. It asks
the menu for the entry `Firmware setup`, which opens the setup of the firmware.

Its interface states the `installation` of `platform.grub_installation`, which `grub_bios` shares:
the tree of the EFI system partition with GRUB at `EFI/BOOT/BOOTX64.EFI`, which the writer of an
image and the installation onto a disk copy onto every EFI system partition of the pool of the
root, and the code for the BIOS, which fills the BIOS boot partition of a disk of the pool firmware
`hybrid`, so such a disk also starts through a BIOS.

Its setting `firmware_drivers`, empty by default, lists drivers of UEFI by the paths of their
images, such as `ext2_x64.efi` of the package `efifs` of the platform, which the firmware loads
before it starts GRUB, in their order: the part `firmware_driver` of the menu signs them, places them
on the EFI system partition and makes an entry `Driver####` of the firmware for each.

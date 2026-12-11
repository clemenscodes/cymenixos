# The core image of GRUB

The core image of GRUB, which `platform.grub_installation` builds for `grub_bios` and `grub_efi`
with `grub-mkimage` from the package `grub` in the `format` its caller names: `i386-pc` for the
BIOS boot partition or the gap before the first partition of a disk, `i386-pc-eltorito` for the
image the BIOS loads from an optical disc through El Torito, or `x86_64-efi` for the program UEFI
starts from the EFI system partition. Its caller adds the `platform_modules` of its firmware, such
as `biosdisk` for the BIOS, to the modules every menu of the bootloader needs: the reading of GPT,
MBR, the volumes of LVM, such as a `/boot` that grows, ext4, btrfs, ZFS, FAT, squashfs and ISO 9660, the search, the menu, the start of Linux and the
graphics of an appearance. Its embedded configuration prints one line, `grub: menu at <path> in
the file system of <kind> <value> on <device>`, so a start that hangs names the step, then searches
the file system of the boot files and reads the menu at `menu_search_path` there, so the image
needs no module and no file of its own on the disk. Where its caller states
`menu_search_identity`, the `file_system_identity` the file system declares, it searches by that
identity, `--fs-uuid` for the kind `uuid`, such as the UUID of ext4 or the volume identifier of
vfat, and `--label` for the kind `label`, the name of a pool of ZFS, so no stale copy of a menu on
another disk is taken for it, and boot files on a plain partition are found as well. Without one,
as for boot files on an optical disc, outside every declared file system, it searches for the menu
itself. Where its caller states `menu_search_hint`, the name GRUB gives the device of the boot
files, such as `lvm/system-files` for a volume of LVM or the volume beneath a pool of ZFS, the
search tries that device first with `--hint` and stops there once it matches, so no other device
is read, and searches every device only where the hinted one does not match. Opening a volume of
LVM scans the disks for the group until the volume is readable, so a disk after the disk of the
group is not read.

Under Secure Boot, GRUB hands every kernel to the verifier `shim_lock`, which asks shim and refuses
the kernel with `shim protocols not found` where no shim started GRUB. Where its caller states
`firmware_verification`, as `grub_installation` does for a declared signature of the start, the
image of `x86_64-efi` is built with `--disable-shim-lock`, so GRUB starts every kernel through
`LoadImage` of the firmware, which checks its signature against `db`, as it does for an image
whose menu GRUB checks with `public_keys`.

# EfiFs

The file system drivers of EfiFs v1.13 of Pete Batard, the read only file systems of GRUB as drivers
of UEFI, which the firmware loads through its `Driver####` entries so that it reads the file system
of the boot files itself. The source is the tag `v1.13` with its submodules `grub` and `gnu-efi`,
each patched with the patch the repository ships for it, `0001-GRUB-fixes.patch` and
`0001-gnu-efi-fixes.patch`, so no patch of its own lives in `foreign_code`. It builds with the MinGW
gcc of nixpkgs as `make ARCH=x64 CROSS_COMPILE=x86_64-w64-mingw32-`, serially, and every driver
lands in `lib/efifs`, such as `ext2_x64.efi`, which reads ext2, ext3 and ext4, `btrfs_x64.efi` and
`zfs_x64.efi`, each an EFI boot service driver. EfiFs offers no driver for squashfs, and none for
FAT, which the firmware reads itself. EfiFs is under the GPL version 3 or later.

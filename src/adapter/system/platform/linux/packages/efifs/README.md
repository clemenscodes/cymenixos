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

Its `patches` are `foreign_code/efifs-device-iterate.patch` of the packages of the platform. EfiFs
implements `grub_device_iterate` of GRUB as a stub that finds no device, so the reader of ZFS of
GRUB inside it never found the other vdevs of a pool and read a pool from the one device its driver
bound to alone, which fails for a pool striped over several disks or with raidz. The patch lists
every handle of the firmware with `EFI_BLOCK_IO_PROTOCOL`, the children of the volume driver among
them, retains a probe of each by its handle that fetches its protocols anew at every iteration, since
a reconnection of the controllers installs them again, and lets `grub_device_open` find such a
probe by its device path after the file systems of the driver itself. The cache of the disk of
EfiFs 1.13 retained a block by its number, the identifier of the medium, its block size and its size
alone, so two disks of the same size returned each other's blocks, as the copies of one partition
on every disk of a pool do; the patch keys every block by its device as well.

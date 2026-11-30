# Image

The adapter `image` of the port `system.storage.disks`: the image of the first disk of the pool of
the root, the file `disk.raw`, which its writer writes in the current directory with the size the
caller states, and which its interface names with the role and the serial of that disk. The disk
has the partition table of the pool of the root, every partition with its identifier, its name and
the type of its purpose, the Linux file system for `data` and the BIOS boot partition for
`boot_code`, and the root partition contains the file system its format states, written by the
formatter of that format under `fakeroot`: ext4 with `mke2fs`, or btrfs with `mkfs.btrfs`, which
fills every subvolume of the file system with the content of its mount point. A root of another
format, a root on a subvolume and a root on a volume of a subpool are errors at the adapter, since
writing an encrypted or a logical volume needs the device mapper of a running kernel. A root
whose partition has no file system, a pool of the root without a disk, and a bootloader that
states an installation in a pool without a partition of the purpose `boot_code` are errors at the
node of the disks. Where the bootloader states an installation, the writer runs it on the disk
with that partition.

The root contains the generation of the machine as the first generation of the profile
`/nix/var/nix/profiles/cymenixos`, the kernel and the initramfs of every flavor in the boot
directory of its bootloader below the name of the generation, the menu with an entry for every
flavor, the default flavor first, and the mount points of the system. Since no interface can name
the generation, the writer takes it as its first argument and places it into the menu and the
boot directory. Where the caller names a file of paths of the store as the third argument, such as
the `store-paths` of the closure of the generation, the root contains every path of it in
`/nix/store`; without it, the machine mounts the store from elsewhere, as a gate shares the store
of its host. The paths of the menu are relative to the mount point of the bootloader. The image
never enters the store: the writer removes its tree, and `writer` names the programs it needs.

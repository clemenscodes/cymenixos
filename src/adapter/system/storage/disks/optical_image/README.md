# Optical image

The adapter `optical_image` of the port `system.storage.disks`: the image of a bootable optical
disc of the machine, the file `disk.iso`, which its writer writes in the current directory and
which its interface names with the role and the serial of the first disk of the pool of the root
as an optical disc. An ISO is a machine whose disks have this adapter.

The disc has the file system ISO 9660 with the names of Rock Ridge, and its volume identifier is
the identifier of the pool of the root, by which the initramfs finds it, such as the identifier
of the pool `iso9660`. A pool of the root without an identifier is an error. The root partition
is a file of squashfs on the disc at the identifier of its partition, written under `fakeroot` by
the `writer` of the interface of that file system, so the initramfs mounts it read only below a layer in
memory, as the file system `squashfs` of the root states. A root of another format and a root on
a volume of a subpool are errors at the adapter, and a root whose partition has no file system
and a pool of the root without a disk are errors at the node of the disks.

The disc contains the bootloader of the machine: the image of its `installation.optical_disc`,
which the firmware loads through El Torito without emulation, and a bootloader without one is an
error. Beside it, the disc contains the kernel and the initramfs of every flavor in the boot
directory of the bootloader below the name of the generation, and the menu of
`platform.boot_menu` with an entry for every flavor, the default flavor first, every path
below the mount point of the boot files of the bootloader, as the bootloader reads them from the
disc.

The root contains the generation of the machine as the first generation of the profile
`/nix/var/nix/profiles/cymenixos` and the mount points of the system, without boot files. Since
no interface can name the generation, the writer takes it as its first argument. Its second
argument is the capacity of the disc, such as `700M`, and an image larger than it is an error of
the writer. Where the caller names a file of paths of the store as the third argument, the root
contains every path of it in `/nix/store`; without it, the machine mounts the store from
elsewhere, as a gate shares the store of its host. The image never enters the store: the writer
removes its trees, and `writer` names the programs it needs.

What the writers of an image share, the errors of the root, the record of the disk and the start
of the writer, is the family `image_writer` beside it, so this adapter retains only its format.

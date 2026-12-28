# Image

The adapter `image` of the port `system.storage.disks`: the image of the first disk of the pool of
the root, the file `disk.raw`, which its writer writes in the current directory with the size the
caller states, and which its interface names with the role and the serial of that disk as a fixed
disk. The disk has the partition table of the pool of the root, which the `creation` its pool
states for that disk writes onto the file, the same program that writes it onto a real disk, and
the root partition contains the root, or, where the description of the table names no partition, the entire file from its first
sector, since such a pool writes no table, so the adapter knows no pool and no tool of a format: every layer
between the partition and the root states its writer in its interface, and the image runs them
from the inside out. The writer creates the file anew and copies the content of every partition in
blocks of 1 MiB to its exact byte, without its empty blocks, so a large disk with little content
takes the time of its content.

Every other partition of the pool whose file system has a mount point and a writer, such as an EFI
system partition or a `/boot` of vfat, receives the tree below its mount point, the deepest mount
point first, which leaves the mount point empty in the root. Before that, the tree of the EFI
system partition of the bootloader lands below the mount point of the partition its `efi_system`
names, and the tree of its boot files below the mount point of its boot files. The code for the
BIOS goes into the BIOS boot partition its `disk` names, or into the gap before the first partition
where it names none, which `boot_errors` admits only on a table that retains the code there.

The file system of the root is written under `fakeroot` by the `writer` of the interface of that
file system: ext4 and btrfs state one, and btrfs fills every subvolume with the content of its
mount point, the subvolume at `/` with the rest of the tree. Where the root is a volume of a
subpool, the file system fills the subpool apart from the `overhead` of the writer of the
subpool, and that writer writes the subpool with the volume into the partition. Where the
unlocking opens the root partition, the image writes a random key of 64 bytes at the
`key_source` of the writer of the unlocking in the tree of the root, so the running machine finds
it there as the key of its factor, the content fills the partition apart from the `overhead` of
that writer, and the writer encrypts the partition with that key, and adds the passphrase in the
file the caller names as the fourth argument, where it names one, such as the passphrase an account
types into the bootloader. Where the caller names a program as the fifth argument, the writer runs
it with the tree of the root once the tree is complete, the key and the archive of the early files
among it, and before it writes the file system, so a gate can leave the disk as another system
left it, such as NixOS before the switch to CymenixOS. A root whose file system states
no writer, a subpool that states no writer or has a volume beside the root, an unlocking that
states no writer, and a policy of the unlocking that names no factor read from a file, which the
image could fill, are errors at the adapter. A root whose partition has no file system, a pool of
the root without a disk, and a bootloader that does not fit
the boot partitions are errors at the node of the disks, as `boot_errors` of `src/core/storage`
states them. Where the bootloader states the installation of a disk, the writer runs it on the
disk with the first sector, the sectors and the number of its BIOS boot partition, or with the gap
before the first partition where it names none.

The root contains the generation of the machine as the first generation of the profile
`/nix/var/nix/profiles/cymenixos`, the kernel and the initramfs of every flavor in the boot
directory of its bootloader below the name of the generation, the menu of `platform.boot_menu`
with an entry for every flavor, the default flavor first, and the mount points of the system.
Where the bootloader states an archive of early files, its writer writes the archive of the first
start in the tree, once the key is there, and the image leaves a copy as `early_files.cpio` in the
current directory, which its interface names as its `early_archive`. Since no interface can name
the generation, the writer takes it as its first argument and writes it into the menu and the
boot directory. Where the caller names a file of paths of the store as the third argument, such as
the `store-paths` of the closure of the generation, the root contains every path of it in
`/nix/store`; without it, the machine mounts the store from elsewhere, as a gate shares the store
of its host. The paths of the menu are relative to the mount point of the bootloader. The image
never enters the store: the writer removes its tree and every file it wrote beside the disk, and
`writer` names the programs it needs.

What the writers of an image share, the errors of the root, the record of the disk and the start
of the writer, is the family `image_writer` beside it, so this adapter retains only its format.

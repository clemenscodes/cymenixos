# transition_infrastructure_storage_mount_table_util_linux

The adapter of the port `mount_table` that reads and changes the mounts with the programs of
util-linux. A path is a mount point where `mountpoint --quiet` ends with 0, and it is none where
the status is 32 or the path does not exist. The EFI system partition is mounted with
`mount --types vfat` on a directory the adapter creates with the mode 0700 first. A single mount
is released with `umount`, and a tree of mounts with `umount --recursive` where its root is a
mount point. To install from a socket, it joins the store of the root to its own: a read only overlay
mounted at `/nix/store` whose lower layers are the store of the system in memory first and
`<root>/nix/store` after it, so the programs of the generation run from the disk, and it leaves it with `umount
/nix/store` before the root is unmounted. Every program that ends with an error yields an error
with its invocation, its status and its standard error.

Before an installation boots its generation below a root, it mounts efivarfs at
`/sys/firmware/efi/efivars` of the running system where the firmware offers it, where
`/sys/firmware/efi` exists and nothing is mounted there yet, so the installation writes the entries
of the firmware at once instead of leaving them to the next activation. It then binds `/dev`,
`/proc`, `/sys` and `/run` of the running system recursively into that root as slaves, so a step of that generation
reaches the devices of the machine, such as a card that signs the boot files, and the recursive
unmount of the root at the end of the installation leaves the trees of the running system alone.

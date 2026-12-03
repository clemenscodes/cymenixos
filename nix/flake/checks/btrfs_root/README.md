# Btrfs root

Boots a machine in QEMU whose root is a file system of btrfs on its partition, with the subvolume
`home` mounted at `/home`, as the adapter `image` of its disks writes it through the writer that
the file system `btrfs` states in its interface. A
program of the flavor checks with `findmnt` that the root is btrfs and that `/home` is the
subvolume `home`, and reports both on the console. The gate fails unless the console states the
second report within 20 seconds from the start of QEMU.

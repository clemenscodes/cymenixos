# Pools

The port `system.storage.pools.(pool)`: a pool, a set of entire disks with their partition table,
named by the roles of its disks and never by the path of a device, since the kernel names devices
in the order it finds them, and every role is a disk of `system.hardware.disks.(disk)`, so a role
that no disk states is an error. A pool with several disks gives every disk the same partitions.
It reads the disks of the machine and the partitions of its collection, and its interface states
its disks, every partition with
its identifier, its size and its position, from which a platform writes the disks, and the block
device of every partition by its name, which a file system or a subpool of a plain partition
reads.

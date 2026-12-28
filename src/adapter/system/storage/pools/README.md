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

Its interface states its `medium`, the medium its partitions live on: a `fixed_disk` by default,
an `optical_disc`, or a `memory_archive` that the initramfs unpacks, so a writer of a disk checks
the medium of the pool of the root without knowing its adapter. Its interface states its
`tables`, the description of the partition table of every role of its disks as JSON, which the
command line `cymenixos` arranges, compares and writes onto a real disk or the file of an image. A
pool `entire_disk` writes no table at all: its single partition is the entire disk, and its
description states no partition, so the command line writes nothing and the layer of the
partition rests on the disk itself. It has no firmware and adds no partition: an EFI system
partition and a BIOS boot partition are partitions the machine declares, as the README of the
partitions states.

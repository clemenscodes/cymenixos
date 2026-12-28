# Entire disk

The adapter `entire_disk` of the port `system.storage.pools.(pool)`: a pool whose disks have no
partition table at all, so not a single byte of the disk stays in plaintext where the partition
is encrypted, not even a table that names its partitions. The single partition of the pool is
the entire disk itself, and a pool of several disks gives every disk that same partition, as
`gpt` gives every disk the same partitions.

The pool takes exactly one partition, of any name. Its position is 1, its size `100%`, the
default, and it states no `preservation`, since the pool takes the entire disk. A second partition
is an error at `partitions`, and a position, a size or a preservation other than these is an error
at its setting below `partitions.<partition>`. The adapter reads the channel `boot_partitions`, and
a partition or a location of the BIOS boot that a bootloader names on the pool is an error at
`partitions`, since no table types it. A pool with an error offers nothing. A role of the pool that no
disk of `system.hardware.disks.(disk)` states is an error at its position in `disks`, through the
check of `src/core/storage`.

The block device of the partition is the disk of its first role, reached by its serial: an early
invocation for every role, in the work of the phase `block_device` at the stage `presence` of the
location of the pool, so after the device manager settled every device, finds the
link below `/dev/disk/by-id` whose name ends in the serial of the disk, or in the serial and the
namespace where the disk states one, as the command line `cymenixos` finds a disk, and links its
device as `/dev/disk/by-serial/<serial>`, or `<serial>_<namespace>`, retried while the disk has
not yet appeared. The invocation is a script of `sh` of busybox, with busybox alone on its `PATH`, as
every script of the initramfs, which contains no bash, and fails at its first failing command.
The adapter offers that work in the channel `early` of the interface linux, for the initramfs of
every flavor, so the device exists before anything opens it. The identifier of every copy of the
partition is the name of that link. The firmware reads no disk without a table, so the device
names no driver of the firmware, and the bootloader retains its files elsewhere.

A partition whose `encryption` is true is offered in the channel `unlocking` of the
interface linux as its location, the names of its pool and of the partition, with the link of every disk as its copy, so
LUKS rests directly on every disk, and a subpool, such as LVM with ZFS inside its volumes, or a
file system rests on the opened devices, exactly as on a partition of `gpt`.

Its interface states the table `entire_disk` and the description of every disk as JSON: the
scheme `entire_disk`, the link name of the disk as its identifier and no partition. The command
line `cymenixos` writes no table for it: it refuses an image with any signature, as for
every table, and hands the whole disk to the layer of the partition, whose probe finds whether the
disk agrees with the declaration, so a disk with anything else is a contradiction that
only an overwrite the account consents to replaces.

An encrypted location that no selected adapter of the channel `unlocking` reads is an error, since the
adapter states that channel in `required_realizations`.

A pool without an error offers in the channel `probes` of the interface `linux` the probe
`partition_table`, the program `entire-disk-probe`, which finds no partition table on any disk of
the pool.

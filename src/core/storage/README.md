# Storage

The structures and the decisions that the ports of `system.storage` share.

- `partition_record` is a partition as its pool states it: its name, the identifier of its copy
  on the first disk and the `identifiers` of the copy on every disk by its role, its position, its
  `number` in the table, its size, its `kind`, a `partition_kind`, and its `ownership`, `system`
  or `foreign` for a partition of another system the pool keeps. The kinds are `data`,
  `bios_boot`, the partition in which a bootloader for the BIOS keeps its code, and `efi_system`,
  the EFI system partition. `partition_table` names the tables a pool writes, `gpt`, `mbr` and
  `iso9660`.
- `firmware_partition` is a partition the firmware of a pool adds: its name, kind, size and the
  file system it has, if any. `firmware_partitions` contains the two of the domain: `bios_boot`
  of 1M without a file system, and `efi_system` of 300M with vfat at `/efi`.
- `preservation` is what a foreign partition states: its identifier on the disk and its kind.
- `block_device` is the device beneath a file system or a subpool: its path and the early step
  after which it exists, or none where the device is there once the devices are settled.
- `partition_reference` is how a machine finds a partition on its disk: by its `identifier` or by
  its `label`, the name of the partition, as a disk another installer partitioned keeps it.
- `encrypted_partition` is a partition that the unlocking opens: the names of its pool and of the
  partition, its identifier and its `partition_reference`, `identifier` by default.
- `subvolume_mount` is the mount point of a subvolume of a file system.
- `root` is the root of a machine: the names of its pool and of its partition, and the name of
  the volume where the root is the file system of a volume of the subpool of that partition.
- `file_system.settings` and `file_system.interface` are the settings and the interface of the
  file system of a partition and of the file system of a volume: the mount point, none where only
  parts of the file system are mounted, the options of every mount, the `owner` of the root of the
  mounted file system, none by default, the format, the device, and
  the `subvolume_mount` of every subvolume by its name, and the `writer`, none where the format
  writes no image, the program that writes the file system with the tree of a directory, its first
  argument, into a file, its second, of the size that file has, or of its own size where the format
  is read only, run by root or under fakeroot, so a writer of a disk knows no tool of a format,
  and the `installation`, none where the format installs on no real device: the `probe` of a
  device, the `creation` of the file system on a device, the `mount` of a device at a mount
  point below a root, each a program, the `growth` of the file system to its grown device,
  none where the format cannot grow, and the `migration`, which changes the file system on a
  device in place to its format where its probe ended with the status `migration`, none where no
  other format converts, and the `shrinkage`, which shrinks the file system on a device by the bytes
  it receives, so an encryption in place gains the room for its header.

`identifiers` derive what a pool writes from the serial of a disk, the name of its pool and the
name of a partition, so they never change and no two disks share one: `partition`, a GUID of
version 4, `disk`, the GUID of a table, and `signature`, the eight hexadecimal digits of a disk of
MBR. `size_errors` checks the sizes of the partitions of a pool: an amount in powers of 1024, such
as `256M`, or a share above 0 and at most 100 percent, such as `33.3%`, and no partition of the
system after one that takes the rest. `boot_errors` checks a bootloader against the pool of the
root: it fills every boot partition the pool has, the pool has one it can fill, a disk of MBR
keeping the code for the BIOS in its gap, and the file system at the mount point of its boot files
is of a format it reads.

`installation_status` is the status with which the `probe` of every layer of the storage ends, so
the program that installs the storage knows no tool: 0, the `presence` of the layer as the
configuration states it; 4, its `absence`, a device without any signature; 5, the
`contradiction`, a device that contains something else; and 6, the `incompleteness` of a layer
that exists but lacks a part, such as a volume of a subpool or a subvolume of btrfs; and 7, the
`migration` of a layer that its adapter changes in place to the configuration, such as a
partition that keeps its place and grows into the free space after it, or an ext4 that becomes
btrfs.

`mount_step_name` names the step that mounts a mount point:
`root` for the root and `mount` followed by the mount point for every other one. `device_retry` is
the retry of an early step that waits for a block device: every 250 milliseconds, for at most 15
seconds. `ancestor_directories` yields the directories above a path, from the top down, so the
ancestors of `/home/alice/.config` are `/home` and `/home/alice`.

`implementation.partition` hands an implementation below a partition its block device as
`device`: the device that the unlocking opens, by the identifier its pool states for the partition,
where the collection of the partitions states the
partition as `ciphertext`, else the device of the partition that its pool states. Where the
partition is `ciphertext` and the machine states no unlocking, it yields the error instead.
`implementation.volume` hands an implementation below a volume the device of the volume that its
subpool states. `implementation.pool` checks the roles of the disks of a pool against the disks
of the machine, the collection it receives as `disks`, and a role that no disk states is an error
at its position in `disks`.

`root_errors` checks a root against the interfaces of the pools by their names and of the
subpools by the names of their pool and their partition: the pool and the partition the root
names exist, the root names a volume exactly where its partition has a subpool, and that volume
is one of the subpool. The path of each error is the field of the root that names what is
missing.

`file_system_adapter.partition` and `file_system_adapter.volume` yield the adapter of a file
system of a partition and of a volume from its port, the ports of the unlocking and of the
storage, its name and the declaration of its format, so a format behaves the same on a partition
and on a volume, with the implementation that receives its device. The file system that the root
of the storage names is the root: its implementation receives the mount point `/`, and a mount
point it states itself is an error, as is the mount point `/` on any other file system, so the
root is stated once, by the storage, and the errors of the declaration stay beside it.
`error_outcome` turns the outcome of an implementation into one with the errors it receives
before the errors of the implementation itself, and
without its contributions, so an adapter that finds an error contributes nothing.

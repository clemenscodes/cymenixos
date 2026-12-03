# Storage

The structures and the decisions that the ports of `system.storage` share.

- `partition_record` is a partition as its pool states it: its name, its identifier, its position,
  its size and its `purpose`, a `partition_purpose`: `data` by default, or `boot_code`, the
  partition in which a bootloader keeps the code its firmware starts from the disk.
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
  parts of the file system are mounted, the options of every mount, the format, the device, and
  the `subvolume_mount` of every subvolume by its name, and the `writer`, none where the format
  writes no image, the program that writes the file system with the tree of a directory, its first
  argument, into a file, its second, of the size that file has, or of its own size where the format
  is read only, run by root or under fakeroot, so a writer of a disk knows no tool of a format.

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

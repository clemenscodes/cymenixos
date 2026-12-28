# Storage

The structures and the decisions that the ports of `system.storage` share. They name concepts
alone: no format of a table, no file system, no tool and no operating system.

- `partition_record` is a partition as its pool states it: its name, the identifier of its copy
  on the first disk and the `identifiers` of the copy on every disk by its role, its position, its
  `index` in the table, its size and its `ownership`, `system` or
  `foreign` for a partition of another system the pool retains. No pool adds a partition of a
  firmware: every partition, the ones a firmware starts from among them, is one the machine
  declares, and no partition states what it is for: the bootloader names the partitions it needs.
- `preservation` is what a foreign partition states: its identifier on the disk.
- `partition_location` is a partition a bootloader names, its `pool` and its `partition`, and
  `disk_location` the location of the code of a bootloader for the BIOS, its `pool` and its `partition`,
  none where the code lives in the gap of the table. `location_mount_point` finds the mount point
  of the file system of a partition location among the file systems a bootloader receives, by the
  entries of their locations.
- `block_device` is the device beneath a file system or a subpool: its path, its
  `firmware_drivers`, the images of the drivers through which the firmware sees the device,
  none needed by default, as for a partition, the driver of the volumes for a volume of a subpool,
  and none at all where the firmware cannot see the device, as for a device the unlocking opens,
  and its `layers`, the `early_layer` of `src/core/startup` of every layer an image without the
  store opens to make the device present, in their order, each subpool adding its own to those of
  the device below it, and none for an opened device, whose unlocking opens it on its own.
- `partition_reference` is how a machine finds a partition on its disk: by its `identifier` or by
  its `label`, the name of the partition, as a disk another installer partitioned retains it.
- `encryption` is whether a partition and a volume state their content encrypted, a boolean.
- `encrypted_location` is a location that the unlocking opens, a partition or a volume at any depth: its
  `location`, the names of its pool, its partition and every volume along its path, and its `copies`,
  each the `block_device` its provider states, with the `role` of its disk, none for a volume.
- `subvolume_mount` is the mount point of a subvolume of a file system.
- `root` is the root of a machine: the names of its pool and of its partition, and the name of
  the volume where the root is the file system of a volume below that partition, at any depth: the
  innermost name of the volume, as the `entry_names` of an offer address a placeholder by one
  name, so `root` names the volume `root` of the subpool below the volume `vault` as well. A name
  that several volumes below the partition share is a collision; the module system has no type
  that takes a text or a list, so the field takes one name and never a path.
- `growth` is the rule by which a volume grows while it is in use: its `reserve`, its `increment` and
  its `limit`, none where the volume grows until its group is full.
- `file_system.settings` and `file_system.interface` are the settings and the interface of the
  file system of a partition and of the file system of a volume: the mount point, none where only
  parts of the file system are mounted, the options of every mount, the `owner` of the root of the
  mounted file system, none by default, the format, the device, and the `mount_stage`, `start`
  where the activation mounts the file system at the start and `initramfs` where the initramfs
  mounts it already, the `subvolume_mount` of every subvolume by its name, the
  `pool_compatibility`, the compatibility of the pool of a file system whose volumes are datasets
  of a pool, none elsewhere, and the `writer`, none where the format writes no image, the program
  that writes the file system with the tree of a directory, its first argument, into a file, its
  second, of the size that file has, or of its own size where the format is read only, run by the
  administrator or in a fake identity of the administrator, so a writer of a disk knows no tool of
  a format, and the `installation`, none where the format installs on no real device: the `probe`
  of a device, the `creation` of the file system on a device, the `mount` of a device at a mount
  point below a root, each a program, the `growth` of the file system to its grown device, none
  where the format cannot grow, and the `migration`, which changes the file system on a device in
  situ to its format where its probe ended with the status `migration`, none where no other
  format converts, and the `shrinkage`, which shrinks the file system on a device by the bytes it
  receives, so an encryption in situ gains the room for its header, and the `swap_file`, none
  where the format retains a swap file as most file systems do: the `creation`, which creates a
  swap file at the path and of the size it receives, and the `offset`, which prints the offset of
  the first extent of the swap file at the path it receives, so the swap knows no tool of a
  format.

`size_errors` checks the sizes of the partitions of a pool: an amount in powers of 1024, such
as `256M`, or a share above 0 and at most 100 percent, such as `33.3%`, and no partition of the
system after one that takes the rest. `boot_errors` checks a bootloader against the pools of the
machine: the pool and the partition its `efi_system` and its `disk` name are declared, and the
file system at the mount point of its boot files is of a
format it reads, and of a pool whose `pool_compatibility` is the one the `pool_compatibilities` of
the bootloader state for that format, since the bootloader and the firmware read no pool whose
features go beyond it. It knows no partition by its name or its mount point, only by the location the
bootloader names, and no type of a table: the adapter of a pool types the partitions the
bootloader names and decides whether its table retains the code for the BIOS in a gap.
`renewal_errors` checks that a directory a machine starts from outlasts a start: the file system
that contains it is none that states it among its `renewed_mount_points`, the mount points a start
empties, unless a persisted directory contains it as well.

`installation_status` is the status with which the `probe` of every layer of the storage ends, so
the program that installs the storage knows no tool: 0, the `conformity` of the layer, which
exists as the configuration states it; 4, the `vacancy` of its location, a device without any
signature; 5, the
`contradiction`, a device that contains something else; and 6, the `incompleteness` of a layer
that exists but lacks a part, such as a volume of a subpool or a subvolume of a file system; and
7, the `migration` of a layer that its adapter changes in situ to the configuration, such as a
partition that retains its location and grows into the free space after it, or a file system that
becomes one of another format.

`device_retry` is the retry of an early invocation that waits for a block device: every 250
milliseconds, for at most 15 seconds. `ancestor_directories` yields the directories above a path,
from the top down, so the ancestors of `/home/alice/.config` are `/home` and `/home/alice`.

A location is the path of names from the pool to a partition or a volume, as `location_names` reads it
from the `entry_path` of an implementation, and `location_key` joins it with dots, such as
`system.disk.vault`, the key by which the module system names a node below a recursion. What a
platform names below a location, such as the device the unlocking opens for it, is decided by the
adapters of that platform, never by the core. The early work of every location states that location,
so the initramfs makes the device of an enclosing location present before it opens
or assembles what the location contains, and a subpool below an encrypted volume follows its
unlocking without depending on the unlocking, which receives the volumes of every subpool and
would else close a cycle.

`ciphertext_names` are the names of the volumes whose `encryption` is true, and
`dataset_errors` refuses a volume of a subpool of datasets that is encrypted or states a rule
of growth, since a dataset is no block device and shares the space of its subpool.
`implementation.pool` checks the roles of the disks of a pool against the disks of the machine,
the collection it receives as `disks`, and a role that no disk states is an error at its position
in `disks`.

`implementation.root` hands the file system that the root of the storage names the mount point
`/`, and a mount point it states itself is an error, as is the mount point `/` on any other file
system, so the root is stated once, by the storage, and the errors of the implementation it wraps
stay beside it.

`root_errors` checks a root against the interfaces of the pools by their names and of the
subpools by their locations: the pool and the partition the root names exist, the root names a volume
exactly where its partition has a subpool, and exactly one volume below the partition, at any
depth, has that name, as `volume_locations` finds the locations of a name below a location. The path of each
error is the field of the root that names what is missing.

`growth_chain` is the chain of the growth of a volume, from the volume up: the growth of the volume
in its subpool with the device, the increment and the limit of its rule, where it states one, the growth
of its opening where it is encrypted, by the `name` of the opening, and the growth of the layer
above it, its file system or its subpool. `installation_tool` is the tool an installation states
by its name, none where the installation or the tool is absent. `growth_errors` refuses a rule of
growth whose chain lacks a tool, and `growth_status` names the status 3, `standstill`, with which
the growth of a volume ends where its subpool is full or it reached its limit, so nothing grew.

`error_outcome` turns the outcome of an implementation into one with the errors it receives
before the errors of the implementation itself, and without its realization, so an adapter that
finds an error offers nothing. `realized_outcome` adds the values of a realization to the
realization of the interface of an outcome, channel by channel.

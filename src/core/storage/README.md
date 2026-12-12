# Storage

The structures and the decisions that the ports of `system.storage` share.

- `partition_record` is a partition as its pool states it: its name, the identifier of its copy
  on the first disk and the `identifiers` of the copy on every disk by its role, its position, its
  `number` in the table, its size, its `type`, the type the partition table records for it as the
  machine declares it, and its `ownership`, `system` or `foreign` for a partition of another system
  the pool keeps. `partition_table` names the tables a pool writes, `gpt`, `mbr` and `iso9660`, and
  `partition_types` the types of the tables the storage checks where a bootloader names a
  partition: on `gpt` the type GUID of an EFI system partition and of a BIOS boot partition, on
  `mbr` the type byte of an EFI system partition. No pool adds a partition of a firmware: every
  partition, an EFI system partition and a BIOS boot partition among them, is one the machine
  declares.
- `preservation` is what a foreign partition states: its identifier on the disk.
- `partition_place` is a partition a bootloader names, its `pool` and its `partition`, and
  `disk_place` the place of the code of a bootloader for the BIOS, its `pool` and its `partition`,
  none where the code lives in the gap of a table `mbr`. `place_mount_point` finds the mount point
  of the file system of a partition place among the file systems a bootloader receives, by the
  entries of their places.
- `block_device` is the device beneath a file system or a subpool: its path and the early step
  after which it exists, or none where the device is there once the devices are settled, and its
  `firmware_drivers`, the images of the drivers of UEFI through which the firmware sees the device,
  none needed by default, as for a partition, the volume driver for a volume of LVM, and none at all
  where the firmware cannot see the device, as for a volume `opened_device` names.
- `partition_reference` is how a machine finds a partition on its disk: by its `identifier` or by
  its `label`, the name of the partition, as a disk another installer partitioned keeps it.
- `encryption` is what a partition and a volume state of their content, `plaintext` or
  `ciphertext`.
- `encrypted_place` is a place that the unlocking opens, a partition or a volume at any depth: its
  `place`, the names of its pool, its partition and every volume along its path, and its `copies`,
  each the `block_device` its contributor states, with the `role` of its disk, none for a volume.
- `subvolume_mount` is the mount point of a subvolume of a file system.
- `root` is the root of a machine: the names of its pool and of its partition, and the name of
  the volume where the root is the file system of a volume below that partition, at any depth: the
  innermost name of the volume, as a contribution addresses a placeholder by one name, so `root`
  names the volume `root` of the subpool below the volume `vault` as well. A name that several
  volumes below the partition share is a collision; the module system has no type that takes a
  text or a list, so the field takes one name and never a path.
- `growth` is the rule by which a volume grows while it is in use: its `reserve`, its `step` and
  its `limit`, none where the volume grows until its group is full.
- `file_system.settings` and `file_system.interface` are the settings and the interface of the
  file system of a partition and of the file system of a volume: the mount point, none where only
  parts of the file system are mounted, the options of every mount, the `owner` of the root of the
  mounted file system, none by default, the format, the device, and
  the `mount_plan`, `start` where a step of the start mounts the file system and `initramfs`
  where the initramfs mounts it already, the `subvolume_mount` of every subvolume by its name, the
  `pool_compatibility`, the
  compatibility of the pool of a dataset of ZFS, none elsewhere, and the `writer`, none where the format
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
system after one that takes the rest. `boot_errors` checks a bootloader against the pools of the
machine: the pool and the partition its `efi_system` and its `disk` name are declared, each
partition states the type of its kind of the table of its pool, an EFI system partition or a BIOS
boot partition, a `disk` without a partition names a pool `mbr`, which keeps the code for the BIOS
in its gap, and the file system at the mount point of its boot files is of a format it reads, and
of a pool whose `pool_compatibility` is the one the `pool_compatibilities` of the bootloader state
for that format, since the bootloader and the firmware read no pool whose features go beyond it. It knows no partition by its name or its mount
point, only by the place the bootloader names.

`installation_status` is the status with which the `probe` of every layer of the storage ends, so
the program that installs the storage knows no tool: 0, the `presence` of the layer as the
configuration states it; 4, its `absence`, a device without any signature; 5, the
`contradiction`, a device that contains something else; and 6, the `incompleteness` of a layer
that exists but lacks a part, such as a volume of a subpool or a subvolume of btrfs; and 7, the
`migration` of a layer that its adapter changes in place to the configuration, such as a
partition that keeps its place and grows into the free space after it, or an ext4 that becomes
btrfs.

`mount_step_name` names the step that mounts a mount point:
`root` for the root and `mount` followed by the mount point for every other one. `mount_order`
receives the steps of a plan and adds to the predecessors of every step `mount <mount point>` the
mount of every mount point above it that the plan contains, so `/boot/efi` is mounted after
`/boot` and never hidden by it. `device_retry` is
the retry of an early step that waits for a block device: every 250 milliseconds, for at most 15
seconds. `ancestor_directories` yields the directories above a path, from the top down, so the
ancestors of `/home/alice/.config` are `/home` and `/home/alice`.

A place is the path of names from the pool to a partition or a volume, as `place_names` reads it
from the `entry_path` of an implementation, and `place_key` joins it with dots, such as
`system.disk.vault`, the key by which the module system names a node below a recursion. The core
decides the names that follow from a place: `mapper_name` joins it with dashes,
`copy_mapper_name` names the copy of a place on a further disk by its role, `<mapper name>--<role>`,
with two dashes, so no copy shares its name with a volume below the place, `opened_device`
is the device the unlocking opens for it, `/dev/mapper/<mapper name>` after the step
`unlocking <mapper name>`, `subpool_step_name` is the step `subpool <place>` that activates the
subpool of a place, and `volume_step_name` is the step `volume <place>` after which the device of a
volume exists, opened where it is `ciphertext`. `container_device` is the device of a place: the
opened device where its encryption is `ciphertext`, else the device it receives. The core names
them, so a subpool below an encrypted volume follows the right step without depending on the
unlocking, which receives the volumes of every subpool and would else close a cycle.

No name of a pool, a partition, a volume or a role of a disk contains a dash, so no two places
share a mapper name and no mapper name contains two dashes in a row that a copy could share:
`implementation.pool` refuses a dash in the name of its pool, of each of its partitions and of
every role it names, and `implementation.subpool` in the name of each of its volumes, each a
`mapper_name_mismatch` at the name.

`implementation.partition` hands an implementation below a partition its block device as
`device`: the container device of the partition, from the device its pool states and the
encryption the collection of the partitions states. `implementation.volume` hands an
implementation below a volume the container device of the volume, from the device its subpool
states and the encryption the collection of its volumes states. `implementation.subpool` hands a
subpool its `place`, its `step_name` and its `device_step`, the step after which its devices
exist: below a partition the step that opens the partition where it is `ciphertext`, else the step
of the device of its pool; below a volume the step of that volume, at any depth. It hands it its
`device` as well: below a partition the container device of the partition, and below a volume the
container device of that volume, from the device the enclosing subpool, its dependency
`enclosing`, states for the volume and the encryption its `volume_settings` state, or nothing
where no subpool encloses it. It adds the
settings of its volumes to its interface as `volume_settings`, and it contributes every
`ciphertext` volume to the unlocking as an encrypted place with the device the subpool states for
it. A subpool whose `volume_kind` is `dataset` refuses a volume that is `ciphertext` or states a
rule of growth, since a dataset is no block device and shares the space of its subpool.
`implementation.pool` checks the roles of the disks of a pool against the disks of the machine,
the collection it receives as `disks`, and a role that no disk states is an error at its position
in `disks`.

`root_errors` checks a root against the interfaces of the pools by their names and of the
subpools by their places: the pool and the partition the root names exist, the root names a volume
exactly where its partition has a subpool, and exactly one volume below the partition, at any
depth, has that name, as `volume_places` finds the places of a name below a place. The path of each
error is the field of the root that names what is missing.

`growth_chain` is the chain of the growth of a volume, from the volume up: the growth of the volume
in its subpool with the device, the step and the limit of its rule, where it states one, the growth
of its opening where it is `ciphertext`, by its mapper name, and the growth of the layer above it,
its file system or its subpool. `growth_errors` refuses a rule of growth whose chain lacks a tool,
and `growth_status` names the status 3, `standstill`, with which the growth of a volume ends where
its subpool is full or it reached its limit, so nothing grew. `file_system_label` is the label of a
file system: its partition, or the path of its volume joined by dashes, so a nested volume `root`
below `vault` is `vault-root` and never shares the label of a volume `root` beside `vault`.

`file_system_adapter.partition` and `file_system_adapter.volume` yield the adapter of a file
system of a partition and of a volume from its port, the port of the storage, its name and the
declaration of its format, and for a volume the `growth` of the platform, so a format behaves the same on a partition
and on a volume, with the implementation that receives its device. The file system that the root
of the storage names is the root: its implementation receives the mount point `/`, and a mount
point it states itself is an error, as is the mount point `/` on any other file system, so the
root is stated once, by the storage, and the errors of the declaration stay beside it.
The file system of a volume with a rule of growth composes its chain from the growth its subpool
states for the volume, the growth of the unlocking where the volume is `ciphertext` and its own
growth, and hands it to `growth`, which contributes the programs that grow the volume to the
bootloader and the service that keeps its reserve to the init. `error_outcome` turns the outcome of an implementation into one with the errors it receives
before the errors of the implementation itself, and
without its contributions, so an adapter that finds an error contributes nothing.

# Location devices

The devices of Linux below the locations of the storage, as `platform.location_devices`, a function of
the core. A location is the path of names from a pool to a partition or a volume, as `location_names` of
`src/core/storage` reads it, and this library decides what Linux names for it.

`mapper_name` joins a location with dashes, the name of the device mapper of the location, and
`copy_mapper_name` names the copy of a location on a further disk by its role,
`<mapper name>--<role>`, with two dashes, so no copy shares its name with a volume below the
location. `opened_device` is the device the unlocking opens for a location,
`/dev/mapper/<mapper name>`, which no firmware sees, and `container_device` is the device of a
location: the opened device where its encryption is encrypted, else the device it receives.
`file_system_label` is the label of a file system: its partition, or the path of its volume
joined by dashes, so a nested volume `root` below `vault` is `vault-root` and never shares the
label of a volume `root` beside `vault`.

No name of a pool, a partition, a volume or a role of a disk contains a dash, so no two locations
share a mapper name and no mapper name contains two dashes in a row that a copy could share.
`implementation.pool` refuses a dash in the name of its pool, of each of its partitions and of
every role it names, before the checks of `implementation.pool` of the core, and
`implementation.subpool` in the name of each of its volumes, each a mismatch at the name.

`implementation.partition` hands an implementation below a partition its block device as
`device`: the container device of the partition, from the device its pool states and the
encryption the collection of the partitions states. `implementation.volume` hands an
implementation below a volume the container device of the volume, from the device its subpool
states and the encryption the collection of its volumes states. `implementation.subpool` hands a
subpool its `location` and its `device`: below a partition the container device of the partition,
and below a volume the container device of that volume, from the device the enclosing subpool,
its dependency `enclosing`, states for the volume and the encryption its `volume_settings` state,
or nothing where no subpool encloses it. It adds the settings of its volumes to its interface as
`volume_settings`, and it offers every encrypted volume in the channel `unlocking` of the
interface linux as an encrypted location with the device the subpool states for it. A subpool whose
`volume_kind` is `dataset` refuses what `dataset_errors` of the core refuses.

`file_system_adapter.partition` and `file_system_adapter.volume` yield the adapter of a file
system of a partition and of a volume from its port, the port of the storage, its name and the
declaration of its format, and for a volume the `growth` of the platform, so a format behaves the
same on a partition and on a volume, with the implementation that receives its device. The root
of the storage is decided by `implementation.root` of the core. The file system of a volume with a
rule of growth composes its chain through `growth_chain` of the core from the growth its subpool
states for the volume, the growth of the unlocking where the volume is encrypted, which
receives the mapper name of the volume, and its own growth, and hands it to `growth`, which
offers the programs that grow the volume in the channel `boot` and the service that retains its
reserve in the channel `services`.

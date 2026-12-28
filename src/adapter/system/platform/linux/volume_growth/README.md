# Volume growth

The programs that grow a volume by its rule `growth`, shared by the file system of a volume and by
the storage, which grows a volume whose top layer is a subpool. It receives the name of the volume,
its mapper name such as `system-boot-files`, the `layers` of its chain from
`cymenixos.storage.growth_chain`, the `sources`, the devices whose mount means that the volume
contains a mount point, its `reserve`, and its `measure`: the `device` whose mount point `df`
measures, or the `program` that prints the free bytes of a subpool. Its `realization` yields the
values of the channels `boot` and `services` of the interface `linux`, which its `realizations`
name, from three programs:

- `volume-chain-<name>` runs the layers of the chain in order, from the volume up. The first, the
  growth of the volume in its subpool, ends with the status 3 where the subpool is full or the
  volume reached its limit, and the chain then ends with 3 and changes nothing else. Once the
  volume grew, the chain writes the record `/run/cymenixos/volume_growth/<name>` and removes it
  only once every layer above the volume grew as well. Where the record exists, a layer above
  the volume failed after the last extension, so the chain extends the volume no further and runs
  only the layers above it again, so a layer that goes on failing, such as an opening that cannot
  resize, never fills the group step by step. The record lives in the memory of the running
  system, so a start of the machine tries the extension again once.
- `volume-growth-<name>` receives a mount point and runs the chain where the source of that mount
  point is one of the sources, else it ends with 3, so the bootloader lists it among its `growths`
  and a transition grows the volume of its boot files through it.
- `volume-reserve-<name>`, a service of the init of every flavor, measures the free bytes every
  minute and runs the chain where they fall below the reserve.

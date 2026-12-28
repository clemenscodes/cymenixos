# Subpool

The port `system.storage.pools.(pool).partitions.(partition).subpool`: a pool inside a partition
or inside a volume, with its `name` and the volumes of its own, such as a volume group of LVM or a
pool of ZFS. A volume states it again through the recursion `volumes/subpool`, so subpools nest to
any depth. It reads its pool, the collection of the partitions and the volumes of its collection,
and below a volume, through `enclosing`, the subpool that encloses it, never itself. It depends
on no unlocking: it offers its encrypted volumes in the channel `unlocking`, and the
unlocking that it read as well would close a cycle. The device below it is the location of its
`entry_path`, and `implementation.subpool` of `src/core/storage` hands it that location and that
device: the opened device of its partition where the partition is encrypted, else the device of
its pool, and below a volume the device of that volume, at any depth. Its early work is the work of
the phase `block_device` at the stage `assembly` of that location, which the initramfs runs after the
presence and the opening of the location and after the work of every shorter location.

Its interface states the block device of every volume by the name of the volume, and its `volume_kind`, `block_device` where every volume is a block
device that a file system, an encryption or a subpool can take, or `dataset`, such as a dataset of
ZFS, which takes none of them and no rule of growth, and its `compatibility`, none by default, the
set of features its pool is limited to, such as `grub` for a pool of ZFS that GRUB and the firmware
read, and its `label`, none by default, the label a reader of GRUB finds on every volume of the
subpool, such as the name of a pool of ZFS, by which GRUB finds the file system of its boot files.
A subpool of block devices states for every
volume the work at the stage `presence` of the location of the volume, which waits for the device of
the volume, so the opening of an encrypted volume and a subpool below that volume follow it. Its interface also states
`volume_settings`, the settings of its volumes, which the core adds, so the storage, which depends
on every subpool, reads the encryption and the growth of a volume of any depth.

Its interface also states its `writer`, where its adapter can write the subpool into a file without
a running kernel: the `program` that receives the file and the name and the file of every volume
and writes the subpool with every volume in it, and the `overhead`, the bytes of the file beyond
the volumes that the subpool retains for itself.

Its interface also states its `installation`, where its adapter installs the subpool on real
devices: the `probe` and the `creation`, which receive the device below the subpool on every disk
of the pool, the `opening`, which makes every volume a block device, and the `closing`. The probe
ends with incompleteness where the subpool lacks a volume, and the creation then creates only what
is missing. The `growth`, none where the subpool cannot grow, receives the same devices once they
grew and grows the subpool into them, and the `free_space`, none where the subpool states none,
prints the bytes the subpool has free, by which the reserve of a volume whose top layer is this
subpool is measured. For every volume, `volumes` states the `probe` and the `creation` of that
volume where it is no block device, such as a dataset of ZFS, which receive its device, so the
installation asks them and not the presence of a device, and its `growth`, which receives the
device of the volume, an increment and a limit and grows the volume by that increment within its subpool,
ending with the status 3 where the subpool is full or the volume reached its limit.

Every device of its interface is a `block_device` with its `layers`, the early layers that make it
present in an image without the store, those of the device below the subpool followed by the layer
of the subpool itself, so a file system of a volume at any depth hands a bootloader every layer
below it without anyone knowing a tool of another layer.

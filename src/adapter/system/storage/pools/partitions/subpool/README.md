# Subpool

The port `system.storage.pools.(pool).partitions.(partition).subpool`: a pool inside a partition,
with its `name` and the volumes of its own, such as a volume group of LVM. It reads the block
device of its partition the same way a file system does, the device the unlocking opens where the
partition is `ciphertext`, and the volumes of its collection. Its interface states the block
device of every volume by the name of the volume, with the early step after which it exists.

Its interface also states its `writer`, where its adapter can write the subpool into a file without
a running kernel: the `program` that receives the file and the name and the file of every volume
and writes the subpool with every volume in it, and the `overhead`, the bytes of the file beyond
the volumes that the subpool keeps for itself.

Its interface also states its `installation`, where its adapter installs the subpool on real
devices: the `probe` and the `creation`, which receive the device of the partition on every disk of
the pool, the `opening`, which makes every volume a block device, and the `closing`. The probe
ends with incompleteness where the subpool lacks a volume, and the creation then creates only what
is missing. The `growth`, none where the subpool cannot grow, receives the same devices once their
partitions grew and grows the subpool into them. Where a volume is no block device, such as a dataset of ZFS,
`volumes` states the `probe` and the `creation` of that volume by its name, which receive its
device, so the installation asks them and not the presence of a device.

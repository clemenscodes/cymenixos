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

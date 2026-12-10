# Volumes

The port `system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume)`: a volume of
a subpool with its size, an amount in powers of 1024 or a share of the subpool such as `80%` where
the subpool divides by shares, as `lvm` does, or none for the remainder of the subpool. A volume has nothing to
implement: its subpool creates and activates it. A volume states what a partition states, as the
owner decided on 2026-12-10: its `encryption`, `plaintext` by default, or `ciphertext`, so the
unlocking opens it before anything reads it, and below it a file system, or a subpool, the
recursion `subpool` to the port of the subpool, nested to any depth, or nothing, such as for a
volume that a swap or another machine uses as a raw device. A volume of a subpool whose volumes are
datasets, such as ZFS, is no block device and takes neither an encryption nor a subpool.

Its setting `growth`, none by default, is the rule by which a volume grows while it is in use: its
`reserve`, the free space below which the volume grows, its `step`, the amount of every growth, and
its `limit`, the size it never passes, each in powers of 1024, such as `1G`, or none, so the volume
grows until its group is full. The growth runs the chain of the layers above the volume in order:
the volume in its subpool, the opening of the unlocking where it is `ciphertext`, and the file
system or the subpool below it. A subpool that can grow its volumes, such as `lvm`, realizes it.

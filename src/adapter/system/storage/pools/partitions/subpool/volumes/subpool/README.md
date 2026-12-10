# Subpool of a volume

The recursion to the port `system.storage.pools.(pool).partitions.(partition).subpool` below a
volume: a volume states a subpool as a partition does, such as a pool of ZFS on a volume of LVM
that LUKS encrypts, and its volumes state a subpool again, to any depth, as in
`pools.system.partitions.disk.subpool.volumes.vault.subpool.volumes.root`. The subpool below a
volume reads the device of that volume: the device the unlocking opens where the volume is
`ciphertext`, else the volume itself, once the subpool above activated it. A volume that is no
block device, such as a dataset of ZFS, takes no subpool.

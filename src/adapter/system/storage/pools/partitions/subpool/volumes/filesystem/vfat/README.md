# Vfat

The adapter `vfat` of the port
`system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume).filesystem`: the
declaration `vfat` of the family `declarations` of the file systems on the block device of its volume, such
as `/boot` on a volume of LVM that the firmware reads through a driver of the volume. It grows
while unmounted: its growth unmounts it, grows it with `fatresize` and mounts it again at every
mount point it had, with the same options.

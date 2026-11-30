# Volumes

The port `system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume)`: a volume of
a subpool with its size, or none for the remainder of the subpool. A volume has nothing to
implement: its subpool creates and activates it. Below it is a file system, or nothing, such as
for a volume that a swap or another machine uses as a raw device.

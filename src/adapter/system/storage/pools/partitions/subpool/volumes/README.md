# Volumes

The port `system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume)`: a volume of
a subpool with its size, or none for the remainder of the subpool. A volume has nothing to
implement: its subpool creates and activates it. Below it is a file system, or nothing, such as
for a volume that a swap or another machine uses as a raw device.

Its setting `growth`, none by default, is the rule by which a volume grows while it is in use: its
`reserve`, the free space below which the volume grows, its `step`, the amount of every growth, and
its `limit`, the size it never passes, each in powers of 1024, such as `1G`. A subpool that can
grow its volumes, such as `lvm`, realizes it.

# LVM

The adapter `lvm` of the port `system.storage.pools.(pool).partitions.(partition).subpool`: a volume
group of LVM, named by the `name` of the subpool, on a partition or on a volume, whose logical
volumes `lvm vgchange` activates in the initramfs as the work of the phase `block_device` at the
stage `assembly` of its location, the location `implementation.subpool` of `src/core/storage` hands it,
so it runs once the device below it is there: after the presence and the opening of its partition
or of the volume it lives on, and after the device manager settled every device. The activation is
retried while a device of the group has not appeared yet, as the import of a pool of ZFS and the
unlocking are. For every volume it adds the work at the stage `presence` of the location of the
volume, which waits for the device of the volume, so the opening of an encrypted volume and a
subpool on that volume follow it, and it offers every encrypted volume in the channel
`unlocking` with its device below `/dev/mapper`.
The device mapper creates the nodes of its volumes itself: the activation states
`activation { udev_sync = 0 udev_rules = 0 }` to lvm, so it neither waits for the device manager
nor leaves the nodes to its rules, and the interface states every volume as `/dev/mapper/<group>-<volume>`, every dash of
both names doubled, as the device mapper names it. Every command of lvm of an install runs with
`--quiet` twice, since lvm still prints what it created or activated with one, so an install
reports each layer once, in its own words, and a prompt of lvm, which none of them expects, ends the
command instead of waiting.

It offers its realization in the channels `devices`, `root`, `early` and `unlocking` of the
interface linux.
The running system receives the tools of lvm2, its configuration `/etc/lvm/lvm.conf`, which names
the helper `lvresize_fs_helper`, and the rules of the device mapper for the device manager,
`device_mapper_rules` of the platform, among them those that respond to the cookies of the device
mapper, so `cryptsetup open` and `lvcreate` return, and those that link every volume as
`/dev/<group>/<volume>` and by the identifier of its file system. They leave out the activation of
a volume group through systemd, since the initramfs activates the group.

The volumes of the subpool are the volumes an installation creates in the group, each with its
name and its size, the rest of the group where it states none.

Its interface states its `writer`, the program `lvm-writer` with the name of the group, the script
`writer.sh`, which writes the group into a file without the device mapper: the label of a physical
volume of LVM2 in the second sector, the header of its metadata at 4 KiB and the metadata of the
group as text after it, each with the checksum LVM computes, and the content of every volume it
receives by its name and its file, in that order, as extents from the first megabyte on.
The group retains its `overhead`, the first megabyte and one extent, for itself, so a volume whose
file fills the rest of the file always fits.

Its setting `extent.size.mebibytes` is the size of every extent of the group, 4 by default, the
size LVM chooses itself, which the writer and `vgcreate --physicalextentsize` both receive. A group
retains the extents of its creation, so a change of the setting costs an installation. The
identifiers of the group, its physical volume and its volumes are random.

A volume without a size takes the rest of the group, so a second one is an error at its `size`, and
so is one beside a volume with a rule of `growth`, which would find no free extent to grow into. A
size that ends in `%`, such as `80%`, is that share of the whole group, `lvcreate --extents 80%VG`,
so one declaration fits disks of every size and leaves the rest free for the growth of the volumes.

Its `installation` states `lvm-probe`, which finds a physical volume of LVM on every device it
receives through `signature-probe`, refuses one of another group, finds one of no group
incomplete, and lists every volume of the
group, `lvm-creation`, which creates the physical volumes, the group, adds every physical volume
of no group to an existing group with `vgextend` and prints `lvm-creation: <device> added to group
<group>`, and creates every missing volume,
every volume with a size first and the rest of the group last, `lvm-opening`, which activates the
group, `lvm-closing`, which deactivates it where it exists and prints `lvm-closing: <group>
deactivated`, and `lvm-growth`, which grows every
physical volume to its grown partition with `pvresize`, so the group gains their free extents. Every call states
`activation { udev_sync = 0 udev_rules = 0 } devices { obtain_device_list_from_udev = 0 }`, so
the installation needs no rules of the device mapper.

For every volume its `installation` states the `growth` `lvm-volume-extension`, which receives
the device of the volume, an increment and a limit, none where the volume grows until its group is full:
it extends the volume with `lvextend` by the extents of the increment, by fewer where the group has
fewer free extents or the limit leaves less, makes the nodes anew with `vgmknodes`, and ends with
the status 3 where the group has no free extent or the volume reached its limit. The chain of growth
of a volume runs it first, and the layers above the volume follow, as the README of the port
`system.storage.pools.(pool).partitions.(partition).subpool.volumes.(volume)` states. Its
`free_space`, `lvm-free-space`, prints the free bytes of the group.

Every volume of its interface states the drivers of the container device of the group, the
`device` the core hands it, followed by the image of `volume_driver` of the platform,
`volume_driver_x64.efi`, in its `firmware_drivers`, since the firmware sees no volume of LVM without
that driver, and none where the firmware cannot see the container, such as a volume of LUKS. The file system on the volume hands it to the bootloader before its own driver, so the
firmware of a GRUB of UEFI loads it where the boot files live on such a volume, and no driver
otherwise. The subpool itself offers no driver, since only the file system knows its mount
point and only the bootloader knows the mount point of the boot files.

Every device of a volume states its `layers`: those of the device below the group, followed by the
layer of the group for an image without the store, such as the unlocker of `linux_unlocker`, which
activates the group with `vgchange` without a device manager and creates the nodes of its volumes
with `vgmknodes`, deactivates it before the image hands over, calls `lvm` of its part
`early_programs`, and needs `MD` and `BLK_DEV_DM` in the kernel of the image.

An encrypted location that no selected adapter of the channel `unlocking` reads is an error, since the
adapter states that channel in `required_realizations`.

It offers in the channel `probes` of the interface `linux` the probe `volumes`, the program
`lvm-volume-probe`, which finds the block device of every volume of the group.

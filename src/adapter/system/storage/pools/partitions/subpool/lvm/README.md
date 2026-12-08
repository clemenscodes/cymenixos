# LVM

The adapter `lvm` of the port `system.storage.pools.(pool).partitions.(partition).subpool`: a volume
group of LVM, named by the `name` of the subpool, whose logical volumes `lvm vgchange` activates in
the initramfs as a block device step, once the device of its partition is there: after the early
step that opens it where the partition is `ciphertext`, else after the marker `device_preparation`, which
follows the device manager.
The device mapper creates the nodes of its volumes itself: the activation states
`activation { udev_sync = 0 udev_rules = 0 }` to lvm, so it neither waits for the device manager
nor leaves the nodes to its rules, and the interface states every volume as `/dev/mapper/<group>-<volume>`, every dash of
both names doubled, as the device mapper names it. Every command of lvm of an install runs with
`--quiet` twice, since lvm still prints what it created or activated with one, so an install
reports each layer once, in its own words, and a prompt of lvm, which none of them expects, ends the
command instead of waiting.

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
receives by its name and its file, in that order, as extents of 4 MiB from the first megabyte on.
The group keeps its `overhead`, the first megabyte and one extent, for itself, so a volume whose
file fills the rest of the file always fits. The identifiers of the group, its physical volume and
its volumes are random.

A volume without a size takes the rest of the group, so a second one is an error at its `size`.

Its `installation` states `lvm-probe`, which finds a physical volume of LVM on every device it
receives through `signature-probe`, refuses one of another group, and lists every volume of the
group, `lvm-creation`, which creates the physical volumes, the group and every missing volume,
every volume with a size first and the rest of the group last, `lvm-opening`, which activates the
group, `lvm-closing`, which deactivates it where it exists, and `lvm-growth`, which grows every
physical volume to its grown partition with `pvresize`, so the group gains their free extents. Every call states
`activation { udev_sync = 0 udev_rules = 0 } devices { obtain_device_list_from_udev = 0 }`, so
the installation needs no rules of the device mapper.

A volume with the rule `growth` of its port, its `reserve`, its `step` and its `limit` in powers of
1024, grows while it is in use. The adapter contributes `lvm-volume-growth` to the `growths` of the
bootloader: it receives a mount point, finds the volume of the subpool that contains it, extends
that volume by its step up to its limit with `lvextend`, makes its nodes anew with `vgmknodes` and
grows its file system online, `resize2fs` for ext2 to ext4 and `btrfs filesystem resize max` for
btrfs, and ends with the status 3 where the volume reached its limit or contains no part of that
mount point. Between transitions, a service `lvm-reserve-<group>-<volume>` of the init of every
flavor checks every minute whether the volume has less free space than its reserve and runs the
same program where it has.

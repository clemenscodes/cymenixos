# LVM

The adapter `lvm` of the port `system.storage.pools.(pool).partitions.(partition).subpool`: a volume
group of LVM, named by the `name` of the subpool, whose logical volumes `lvm vgchange` activates in
the initramfs as a block device step, once the device of its partition is there: after the early
step that opens it where the partition is `ciphertext`, else after the marker `device_preparation`, which
follows the device manager.
The device mapper creates the nodes of its volumes itself, since no device manager runs in the
initramfs, and the interface states every volume as `/dev/mapper/<group>-<volume>`, every dash of
both names doubled, as the device mapper names it.

The running system receives the tools of lvm2, its configuration `/etc/lvm/lvm.conf`, which names
the helper `lvresize_fs_helper`, and the rules of lvm2 for the device manager, among them those
that answer the cookies of the device mapper, so `cryptsetup open` and `lvcreate` return.

The volumes of the subpool are the volumes an installation creates in the group, each with its
name and its size, the rest of the group where it states none.

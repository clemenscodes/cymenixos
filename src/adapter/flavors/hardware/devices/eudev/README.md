# Eudev

The adapter `eudev` of the port `flavors.(flavor).hardware.devices`. While the system starts, it starts the
daemon of eudev, triggers an event for every device, and waits until every event is settled. The
rules of eudev itself, which load the module of every device, every file of rules it receives and
the rules below `lib/udev/rules.d` of every package of rules it receives form one directory,
`/etc/udev/rules.d`, where a later rule of the same name replaces an earlier one. The machine has every group those rules
give a device: `audio`, `cdrom`, `clock`, `dialout`, `disk`, `input`, `kmem`, `kvm`, `lp`, `render`, `sgx`,
`tape`, `tty` and `video`. It also has the group `game_controller`, and every
access the authorization contributes becomes the file `72-access.rules` of `access`, which gives the
devices of every resource kind its group and the mode `0660`, so a device is reached only through
a grant, and marks the devices of a kind that a grant binds to presence with the marker of the
login. Every account of a static access becomes a member of the groups of its kind, and an access
to a kind eudev knows no devices of is a mechanism absence.

It also hands the initramfs its early steps: in `steps.devices`, a link of `/etc/udev/rules.d` to
the rules of its package, its daemon, the trigger of an event for every device and the wait until
every event is settled, and in `steps.completion` the end of its daemon, with the package as a
content of the image.

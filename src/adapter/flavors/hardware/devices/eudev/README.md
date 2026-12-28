# Eudev

The adapter `eudev` of the port `flavors.(flavor).hardware.devices`. While the system starts, its invocations in
the phase `start` of the channel `services` start the daemon of eudev, trigger an event for every
device, and wait until every event is settled. A
device of the device mapper, one with the attribute `dm/name`, receives the event `change` in
location of `add`: the initramfs created it, and the rules of the device mapper treat an `add` without
the database of its creation as a device that has no table yet and give it no link, so only
`change`, the event of the kernel once a table is active, links it, such as by the identifier of
its file system. The
rules of eudev itself, which load the module of every device, every file of rules and the rules
below `lib/udev/rules.d` of every package of rules offered in the channel `devices` of the interface
`linux`, and the `rules` of the port, each the file `<name>.rules`, form one directory,
`/etc/udev/rules.d`, where a later rule of the same name replaces an earlier one. The machine has every group those rules
give a device: `audio`, `cdrom`, `clock`, `dialout`, `disk`, `input`, `kmem`, `kvm`, `lp`, `render`, `sgx`,
`tape`, `tty` and `video`. It also has the group `game_controller`, and every
access the authorization offers in the channel `devices` becomes the file `72-access.rules` of `access`, which gives the
devices of every resource kind its group and the mode `0660`, so a device is reached only through
a grant, and marks the devices of a kind that a grant binds to presence with the marker of the
login. Every kind a peripheral offers there joins the kinds eudev knows, with every match of its
devices and a group of its own name, which the machine has as well. Every account of a static
access becomes a member of the groups of its kind, and an access to a kind eudev knows no devices
of is a mechanism absence.

It also offers the initramfs its early invocations, in their order: in `phases.devices`, a link
of `/etc/udev/rules.d` to the rules of its package, its daemon, the trigger of an event for every
device and the wait until every event is settled, and in `phases.completion` the end of its
daemon, with the package as a content of the image.

Both waits until every event is settled end at the `time_bound` of the `settlement` of the port,
as `udevadm settle --timeout`, or at the bound of `udevadm` itself where the port states none.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `root`, `services` and `early` of that interface, each a list
of values in the structure of its channel.

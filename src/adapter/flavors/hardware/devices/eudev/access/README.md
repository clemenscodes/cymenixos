# Access

The rules of eudev that give the devices of every resource kind its group and its mode, and hand
them to the active local session where a grant binds them to presence. `groups` names the group of
every kind: `render` for the cards and render nodes of `graphics`, `audio` for `audio`, `video` for
the nodes of video and media of `camera`, `game_controller` for the joysticks among the input
devices, `dialout` for the serial ports of `serial_port`, `kvm` for `hardware_virtualization` and the nodes of
vhost, and `tss` for the resource managers `/dev/tpmrm*` of `trusted_platform_module`, while the
raw `/dev/tpm*` stays with the machine. `outcome` takes the access the device manager receives and
the `device_kinds` the peripherals contribute, each with its name and the matches of its devices,
which join the kinds with a group of the name of the kind, and yields the `groups` of every kind, the `text` of the file `72-access.rules`, a line `GROUP` and `MODE="0660"` for every
device of every kind, so a device is reached only through a grant, whatever the defaults of eudev,
and a line `TAG+=` with the session marker of every access that names one, before the rules of
the login read the marker; the `memberships` of every account of an access in the groups of its
kind; and `unknown_kind_names`, the kinds of an access eudev knows no devices of.

# Bluez

The adapter `bluez` of the port `flavors.(flavor).hardware.radio.bluetooth`, with the bluez of its
`package`, that of nixpkgs by default. It runs the daemon of BlueZ as the service `bluetooth`,
which starts only once the system bus runs, since the daemon ends where it finds no bus, and
writes `/etc/bluetooth/main.conf` from the `controller` of the port and the `enabled_features` of
its settings, and `/etc/bluetooth/input.conf`, which states whether the `human_interface_devices`
of its settings are handled by the `kernel`, as by default, or by the daemon in `userspace`.
It gives the message bus the policy of BlueZ in `foreign_code/bluetooth.conf`, which lets root own
and reach the daemon and admits no other caller, so the default of the package, which admits every
caller, never reaches the bus. It states to the authorization two realizations through the messages
of the bus, so the authorization gives every account a grant of bluetooth names the policy of the
bus for exactly those messages: `bluetooth.use` sends the messages that use the devices already
paired, the object manager, the introspection, the reading of the properties, the connection and
the disconnection of a device and of its profiles, the media, the profiles, the providers of the
battery and the attributes of GATT, and `bluetooth.administer` sends every message to `org.bluez`,
so the use never powers, pairs or configures the controller. It gives the device manager the rules of `hid2hci` and opens no device to
every account: a game controller is reached through the grant `game_controller.use` of the
authorization alone. It turns off the autosuspend of `btusb`
through a parameter of the kernel and creates the state directory `/var/lib/bluetooth` while the
machine activates, which it hands to `system.storage.persistence`, so the pairings and their keys
stay on a machine whose root starts empty.

The adapter knows no manager of bluetooth: a manager, such as blueman, is an adapter of the port
`flavors.(flavor).hardware.radio.bluetooth.manager`, which brings its own mechanism and policies.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `services`, `bus`, `authorization`, `devices`, `drivers`,
`root` and `persistence` of that interface, each a list of values in the structure of its channel.

It offers the probe `bluez` in the channel `probes`, which expects bluetoothd to run.

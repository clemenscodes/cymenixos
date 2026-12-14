# Xremap

The adapter `xremap` of the port `flavors.(flavor).hardware.peripherals.input.remapping`. It runs
xremap, the package of its settings, as the service `xremap` of the init: `setpriv` starts it as
the service account `xremap`, a member of the groups `input` and `uinput`, without any capability
and with no new privileges. It watches the input devices and applies the modifier maps of the
port. It writes them to `/etc/xremap/config.yml` in the form xremap reads: every modifier map
fills the rule of `foreign_code/modifier_map.json`, a file in the format of xremap, with its key,
the key of its modifier, and the key and the timeout of its tap. Every modifier map makes its key
act as the key of its modifier while another key is pressed with it, and as the key of its tap
when it is pressed on its own.

Reading every input device and creating input devices are escalations, so the adapter states the
needs `input_devices.read` and `input_device_creation.create` of its identity to the authorization, which the operator acknowledges at
`flavors.(flavor).security.authorization.service_accounts.xremap.acknowledgement`. The adapter
loads the module `uinput` and gives the device manager the rule of `foreign_code/uinput.rules`:
the group `uinput` owns `/dev/uinput` with the mode 0660, and no session reaches it.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `services`, `authorization`, `devices`, `early` and `root` of
that interface, each a list of values in the structure of its channel.

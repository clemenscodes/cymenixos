# OpenRGB

The adapter `openrgb` of the port `flavors.(flavor).hardware.peripherals.lighting`, with the OpenRGB
of its `package`, by default the OpenRGB of the directory `package`, whose code runs only the
detectors its settings name. It runs the SDK server of OpenRGB as the service `openrgb` of the init:
a program of invocations, `lighting-server`, that writes `/var/lib/OpenRGB/OpenRGB.json`, the settings of the server with every detector
of its `detectors` enabled and every other disabled, and then hands off to the server through
`setpriv` as the service account `openrgb`, without capabilities and without new privileges, on
`127.0.0.1` at the `port` of its `server`, 6742 by default, with `/var/lib/OpenRGB` as the directory
of its configuration, which an invocation of the phase `transition` of every activation creates
for the account. That directory is its `HOME` as well: OpenRGB creates its default directory of
configuration below `HOME` before it reads its arguments, and aborts where it may not.

The server reaches the devices of its `access` and no other: every device of
`universal_serial_bus_devices` by its `vendor` and its `product`, through its nodes of `hidraw` and
of `usb`, and every bus of `inter_integrated_circuit_buses`, the buses of the devices of
`peripheral_component_interconnect_devices` by their address, such as `0000:01:00.0` of a graphics
card, and the buses of `adapter_names` by their name, such as `SMBus PIIX4 adapter port 0 at 0b00`
of the memory. Its realization in the channel `devices` contains a rule for each that makes the account
`openrgb` their owner, and where a bus is stated, its realization in the channel `drivers` names the
module `i2c-dev` to load at every start, which makes the buses devices at all. The adapter declares
both to the authorization as needs of its service account
`openrgb`, realized by the rules of the device manager: the resource `lighting_controller` for the
devices on the universal serial bus, and the resource `inter_integrated_circuit_bus` for the buses,
an escalation, since a write to a bus can damage the memory, so the authorization of the flavor
acknowledges it for `service_accounts.openrgb`.

The program `lighting` switches the lighting: `lighting on`, `lighting off`, `lighting toggle`,
`lighting status` and `lighting brightness 50`, `+25` or `-25`. It runs `cymenixos lighting`, the
family `crates/lighting` with `/etc/lighting/configuration.json`, which names the server and every
server of `additional_servers`, each a `host` and a `port`, such as the server of `lian-li-linux`,
and every device of the port with its controller, its looks and its zones. The adapter depends on the
theme of the flavor, `flavors.(flavor).appearance.theme`, where the flavor states one, and a look
that states no `colors` takes a color of that theme, as its six hexadecimal digits: the
`illumination` takes the `accent` of the palette and the `darkness` takes its `shadow`. Its setting
`appearance` is the exception of the lighting, a structure of the core `appearance`: its `theme`
replaces the values of the theme it states. The colors a look states always win, and without a
theme, or with `appearance.theme = null` in its settings, every look retains its colors
as the configuration states them. An exception of the theme without a theme is
an error of the concern. The client retains its
state below the state directory of the account that runs it. The interface of the adapter offers the
client as the commands of the port: `lighting status`, `lighting toggle` and `lighting brightness`,
each by its path in the store. The server listens without
authentication, so every account of the machine reaches it.

The devices of `virtual_machines` are the bus addresses of the devices a guest of the hypervisor may
take, such as a graphics card whose buses the server retains open, which would retain the card from
leaving the machine for the guest. Its realization in the channel `hypervisor` contains a hook for
them: before a guest takes one,
the program of `pause.sh` marks the guest below `/run/lighting/pauses` and ends the server, and once
the guest released it, the program removes the mark. Every start of the server first waits, in the
first invocation of `lighting-server`, for a minute at most, a second at a time, until no guest is marked, and starts again from there while one is, so the
server pauses as long as a guest has a device.

Its realization in the channel `tasks` contains a task for every time of the `schedule` of the port:
`lighting-darkness` runs `lighting off` and
`lighting-illumination` runs `lighting on`, each at its `hour` and its `minute`, with the state of
the scheduled switches below `/var/lib/lighting`.

It is built for the interface `linux` of the system, which it states in its `kernel_interfaces`, and
offers its realization in the channels `services`, `devices`, `drivers`, `hypervisor`, `tasks`,
`authorization`, `probes` and `root` of that interface, each a list of values in the structure of its
channel. Its probe opens a connection to the port of the server, which a server that aborts at its
start never opens, while a search for its process would find it for a moment at every restart.

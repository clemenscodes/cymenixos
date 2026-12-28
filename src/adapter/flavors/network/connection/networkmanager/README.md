# NetworkManager

The adapter `networkmanager` of the port `flavors.(flavor).network.connection`: NetworkManager with
the plugin `keyfile` and its own DHCP client. It manages the `managed_device_kinds` of the port,
wwan, wifi and ethernet, and no other, by the types NetworkManager names its devices with: a
modem of wwan is of the type `gsm`, `cdma` or `modem`, never `wwan`. Where the machine has a name resolution, NetworkManager
hands it the nameservers of every network through the `resolvconf_program` that the resolution
offers in the channel `name_resolution` of the interface `linux`, with `rc-manager=resolvconf`; otherwise
it writes `/etc/resolv.conf` itself. NetworkManager reads the path of that program only as it is
built, through its option `resolvconf` of Meson, so where a resolution is present the adapter
builds its NetworkManager with that option set to the `resolvconf_program`, and knows no adapter of
the resolution. Its configuration is `/etc/NetworkManager/NetworkManager.conf`. It sets
`retain-configuration=no`, so it activates the profile the machine states on an interface that the
initramfs already raised, and the network that unlocked the machine never goes down.

The adapter builds its own NetworkManager from the one the platform hands it, which already reads
the firmware below `/usr/lib/firmware` and calls the agent helper of polkit at
`/usr/lib/polkit-1/polkit-agent-helper-1`, where the adapter of the authorization writes it. Its
NetworkManager links no library of systemd: it finds the sessions and the suspension of the
machine through elogind, logs without the journal of systemd, finds its devices through the
`libudev` of eudev, and uses no ConsoleKit. It is built without the cloud setup, so neither
`nm-cloud-setup` nor its scripts, which call `systemctl`, exist in the dispatcher directories. The
services, the device rules, the policies of the bus, the actions of the authorization and the
programs of the root all use this one NetworkManager.

It runs these services of the service manager: `network_manager`; `network_manager_dispatcher`,
which stays alive so that the bus finds the dispatcher without starting it; `wpa_supplicant`,
controlled over the bus by NetworkManager; and `modem_manager`, ModemManager, where wwan is among
the managed device kinds, since NetworkManager reaches a modem only through it. `wpa_supplicant`
runs as the account `wpa_supplicant` with the capabilities `net_admin` and `net_raw` alone,
and reads `/etc/wpa_supplicant/wpa_supplicant.conf`, which opens its control
socket below `/run/wpa_supplicant/control` to the group `wpa_supplicant`. Its setting
`supplicant.frame_protection` is `null` by default, no protection as wpa_supplicant has it, or
`option` or `requirement`, the protected management frames of 802.11w, and its setting
`supplicant.background_scan`, none by default, states the `threshold` of the signal in dBm and
the `intervals` of the module `simple`, for a `weak_signal` below it and a `strong_signal` above
it, in whole seconds, at which the supplicant looks for a better access point.

Its setting `hardware_address` states which hardware address NetworkManager gives a device of
`ethernet` and of `wifi`, `preservation` by default, which retains the address the device has, or
`permanence`, `randomization` or `stability`, an address derived from the connection that stays
the same, and its `scan_randomization`, `true` by default, which hides the address of the card while it
scans, or `false`.

NetworkManager and ModemManager ask the authorization over the bus as they start, so
`network_manager` and `modem_manager` name the port of the authorization among their
`awaited_ports` beside the bus among their `dependencies`: where the flavor has an authorization,
they wait for its services, and where it has none, they start without it. The adapter knows no
adapter of the authorization and depends on no port of it, since it offers its actions in the
channel `authorization` that the authorization reads, and that dependency would be a cycle. Both
log to their standard error, which their log records, since a machine has no socket of syslog:
NetworkManager through `--debug`, which retains the level of its configuration and only adds the
standard error, and ModemManager through `--log-file=/dev/stderr`, since without a file it opens
syslog with the option that writes every message it cannot send to `/dev/console` as well, so
every message would reach the console of the machine.

No group controls NetworkManager: an account observes, connects and configures the networks only
through the grants of `network_connections`. The adapter realizes them for the authorization:
`observe` through the messages to NetworkManager on the bus of the system, which answers every
caller that reaches it, `connect` through the action `network-control` of NetworkManager, and `configure` through its
actions that modify the settings of the system and of an account and switch the network and the
wifi on and off, so the authorization knows no action of NetworkManager. The adapter offers the
policies, the device rules and the actions of NetworkManager, `wpa_supplicant` and ModemManager in
the channels `bus`, `devices` and `authorization` of the interface `linux`, its services in the
channel `services`, and its programs, account, files and the invocations of the phase `transition` in the channel `root`. Every activation loads the module `ctr` of the kernel, creates `/run/pppd/lock`
for pppd, and adds the wireless regulatory database to the firmware, so a wifi card uses the
channels and the power its country allows.

Every network of `wifi.networks` is a profile that every activation writes below
`/run/NetworkManager/system-connections`, with `autoconnect` set to its `automatic_connection`,
with the management of its key, `wpa-psk` for
`pre_shared_key` and `sae` for `simultaneous_peer_authentication`, `hidden` where its
`concealment` is true, and with the passphrase it reads at that moment from where the adapter of
the secrets writes the secret of the `passphrase` of the network, which the adapter offers as the
secret `network/wifi/<profile>/passphrase` in the channel `secrets` of the interface `linux`, and
with the SSID it reads the same way from the secret `network/wifi/<profile>/secret_name` where the
network states a `secret_name` instead of its `name`, and a running
NetworkManager reloads them, while one that has not started yet reads them when it starts, so the
invocation asks NetworkManager without an error where none runs. No passphrase reaches the store.
It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`, as a
`required_map`, so a flavor without one is an error at the adapter, whether or not it states a
secret, and it reads the path of a secret from the publication of the adapter of the secrets that
claims it. The adapter offers
`/var/lib/NetworkManager` in the channel `persistence` of the interface `linux`, so where the machine retains a
persistence, the state of NetworkManager survives every start.

Every network of `ethernet.networks` is a profile of the type `ethernet` that the same invocation writes
beside them, with the mode `0600`, which connects by itself on every device of ethernet, unless its `automatic_connection` is false, with its
`priority` as the priority of its autoconnection, so NetworkManager brings the wire up at every
start without a hand. Where the wire and a wifi network are both up, the route of the wire wins,
since NetworkManager gives a device of ethernet a lower metric than one of wifi.

The method of the addressing of a network becomes the method of NetworkManager: `automatic` is
`auto`, `link_local` is `link-local`, `shared` retains its name, and none is `disabled`. A
`fixed_address_version_4` becomes the method `manual` of version 4 with `address1`, the address and
its gateway, and `dns`, its name servers.

Where a wifi network states `cable_precedence`, the adapter installs the program
`network-cable-precedence` as the executable file
`/etc/NetworkManager/dispatcher.d/cable-precedence` in the channel `root`, so the dispatcher of
NetworkManager runs it at every event. It acts on the events `up` and `down` and on a run without
an event, and ends at once on every other: those alone change which device is connected, a cable
that is connected at the start gives `up` as well, and NetworkManager sends `hostname` before it
takes its name on the bus, when `nmcli` ends with status 8 since it finds no NetworkManager. An
`up` or a `down` without NetworkManager remains an error. The build of the program runs it on each
of these events without a bus. While a device of the type `ethernet` is connected, the program
takes every such network down and sets its `connection.autoconnect` to `no`; while none is, it
restores the `autoconnect` of its `automatic_connection`, so NetworkManager joins it again by
itself. It changes the setting only in memory, through `nmcli connection modify --temporary`, and
only where it differs, so the profiles of the activation stay as they are. Every activation runs it
again after it reloads the profiles, since the reload restores the `autoconnect` of every profile.

It offers the probe `network_manager` in the channel `probes`, which expects NetworkManager to run.

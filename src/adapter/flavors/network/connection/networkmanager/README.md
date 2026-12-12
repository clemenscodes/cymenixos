# NetworkManager

The adapter `networkmanager` of the port `flavors.(flavor).network.connection`: NetworkManager with
the plugin `keyfile` and its own DHCP client. It manages the `managed_device_kinds` of the port,
wwan, wifi and ethernet, and no other, by the types NetworkManager names its devices with: a
modem of wwan is of the type `gsm`, `cdma` or `modem`, never `wwan`. Where the machine has a name resolution, NetworkManager
hands it the nameservers of every network as a record through `resolvconf`; otherwise it writes
`/etc/resolv.conf` itself. Its configuration is `/etc/NetworkManager/NetworkManager.conf`.

The adapter builds its own NetworkManager from the one the platform hands it, which already reads
the firmware below `/usr/lib/firmware` and calls the agent helper of polkit at
`/usr/lib/polkit-1/polkit-agent-helper-1`, where the adapter of the authorization places it. Its
NetworkManager links no library of systemd: it finds the sessions and the suspension of the
machine through elogind, logs without the journal of systemd, finds its devices through the
`libudev` of eudev, and uses no ConsoleKit. It is built without the cloud setup, so neither
`nm-cloud-setup` nor its scripts, which call `systemctl`, exist in the dispatcher directories. The
services, the device rules, the policies of the bus, the actions of the authorization and the
programs of the hierarchy all use this one NetworkManager.

It runs these services of the service manager: `network_manager`; `network_manager_dispatcher`,
which stays alive so that the bus finds the dispatcher without starting it; `wpa_supplicant`,
controlled over the bus by NetworkManager; and `modem_manager`, ModemManager, where wwan is among
the managed device kinds, since NetworkManager reaches a modem only through it. `wpa_supplicant`
runs as the account `wpa_supplicant` with the capabilities `net_admin` and `net_raw` alone,
and reads `/etc/wpa_supplicant/wpa_supplicant.conf`, which opens its control
socket below `/run/wpa_supplicant/control` to the group `wpa_supplicant`.

NetworkManager and ModemManager call polkit over the bus as they start, so where the flavor has
an authorization, which the adapter reads from the manifest of the assembly, `network_manager` and
`modem_manager` wait for its services beside the bus. The adapter cannot depend on the port of the
authorization, since it contributes its actions to it, and that dependency would be a cycle. Both
log to their standard error, which their log records, since a machine has no socket of syslog:
NetworkManager through `--debug`, which keeps the level of its configuration and only adds the
standard error, and ModemManager through `--log-file=/dev/stderr`, since without a file it opens
syslog with the option that writes every message it cannot send to `/dev/console` as well, so
every message would reach the console of the machine.

No group controls NetworkManager: an account observes, connects and configures the networks only
through the grants of `network_connections`, which the authorization translates into the actions
of NetworkManager. The adapter hands the bus, the device manager and the
authorization the policies, the device rules and the actions of NetworkManager, `wpa_supplicant`
and ModemManager. Every activation loads the module `ctr` of the kernel, creates `/run/pppd/lock`
for pppd, and adds the wireless regulatory database to the firmware, so a wifi card uses the
channels and the power its country allows.

Every network of `wifi.networks` is a profile that every activation writes below
`/run/NetworkManager/system-connections`, with the passphrase it reads at that moment from the `file` of the
`passphrase` of the network, or from its `variable` among the lines of `wifi.secret_file`, and a running NetworkManager reloads them, while one that has not started yet reads them when it starts, so the step asks NetworkManager without an error where none runs. The texts of a profile
may name variables as `$name`, and the lines `name=value` of `wifi.secret_file` give their
values, so that neither a network name nor a passphrase reaches the store. The adapter hands
`/var/lib/NetworkManager` to the persistence of the machine, so where the machine keeps a
persistence, the state of NetworkManager survives every start.

Every network of `ethernet.networks` is a profile of the type `ethernet` that the same step writes
beside them, with the mode `0600`, which connects by itself on every device of ethernet with its
`priority` as the priority of its autoconnection, so NetworkManager brings the wire up at every
start without a hand. Where the wire and a wifi network are both up, the route of the wire wins,
since NetworkManager gives a device of ethernet a lower metric than one of wifi.

The method of the addressing of a network becomes the method of NetworkManager: `automatic` is
`auto`, `link_local` is `link-local`, and `shared` and `disabled` keep their names. A
`fixed_address_version_4` becomes the method `manual` of version 4 with `address1`, the address and
its gateway, and `dns`, its name servers.

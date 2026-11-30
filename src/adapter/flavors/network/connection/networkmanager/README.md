# NetworkManager

The adapter `networkmanager` of the port `flavors.(flavor).network.connection`: NetworkManager with
the plugin `keyfile` and its own DHCP client. It manages the `managed_device_kinds` of the port,
wwan, wifi and ethernet, and no other. Where the machine has a name resolution, NetworkManager
hands it the nameservers of every network as a record through `resolvconf`; otherwise it writes
`/etc/resolv.conf` itself. Its configuration is `/etc/NetworkManager/NetworkManager.conf`.

It runs these services of the service manager: `network_manager`; `network_manager_dispatcher`,
which stays alive so that the bus finds the dispatcher without starting it; `wpa_supplicant`,
controlled over the bus by NetworkManager; and `modem_manager`, ModemManager, where wwan is among
the managed device kinds, since NetworkManager reaches a modem only through it. `wpa_supplicant`
runs as the account `wpa_supplicant` with the capabilities `net_admin` and `net_raw` alone,
and reads `/etc/wpa_supplicant/wpa_supplicant.conf`, which opens its control
socket below `/run/wpa_supplicant/control` to the group `wpa_supplicant`.

No group controls NetworkManager: an account observes, connects and configures the networks only
through the grants of `network_connections`, which the authorization translates into the actions
of NetworkManager. The adapter hands the bus, the device manager and the
authorization the policies, the device rules and the actions of NetworkManager, `wpa_supplicant`
and ModemManager. Every activation loads the module `ctr` of the kernel, creates `/run/pppd/lock`
for pppd, and adds the wireless regulatory database to the firmware, so a wifi card uses the
channels and the power its country allows.

Every network of `wifi.networks` is a profile that every activation writes below
`/run/NetworkManager/system-connections`, with the passphrase it reads from the `passphrase_file`
of the network at that moment, and a running NetworkManager reloads them. The texts of a profile
may name variables as `$name`, and the lines `name=value` of `wifi.secret_file` give their
values, so that neither a network name nor a passphrase reaches the store. The adapter hands
`/var/lib/NetworkManager` to the persistence of the machine, so where the machine keeps a
persistence, the state of NetworkManager survives every start.

The method of the addressing of a network becomes the method of NetworkManager: `automatic` is
`auto`, `link_local` is `link-local`, and `shared` and `disabled` keep their names.

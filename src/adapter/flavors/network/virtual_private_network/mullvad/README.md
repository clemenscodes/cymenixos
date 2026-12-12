# Mullvad

The adapter `mullvad` of the port `flavors.(flavor).network.virtual_private_network`: the
daemon of Mullvad as the service `mullvad_daemon`, and the service `mullvad_setup`, which waits
for the daemon, logs in with the account in the file `account_file` names unless the daemon
already knows that account, switches auto-connect on where the `connection.start` of the port is
`automatic` and off where it is `manual`, the default, switches lockdown mode on where its setting
`lockdown` is true and off where it is false, the default, keeps the local network reachable where
the `local_network` of the port is `access` and blocks it where it is `isolation`, and blocks the
kinds of content that `blocked_content` names in the DNS of Mullvad, among `advertisements`,
`trackers`, `malware`, `gambling`, `adult_content` and `social_media`.

Its setting `tunnel.internet_protocol_version_6` is true by default and sends IPv6 through the
tunnel, since the firewall of Mullvad refuses every connection over IPv6 outside the tunnel, so a
host that resolves to an address of IPv6 first stays reachable. Its settings
`tunnel.quantum_resistance`, `tunnel.traffic_analysis_defense`, which is DAITA, and
`tunnel.obfuscation`, among `automation`, `absence`, `wireguard_port`,
`transmission_control_encapsulation`, `shadowsocks`, `quic` and
`lightweight_wireguard_obfuscation`, and its settings of the `relay`, its `location` by its
`country`, `city` and `host`, its `providers`, its `ownership`, `possession` for the relays Mullvad
owns or `rental` for rented ones, and its `multihop` with the location of its `entry`, are none by
default, so the setup leaves each of them to the state of the daemon, and set it where they are
stated.

Where `connection.start` is `automatic`, the setup connects. Where its setting `reconnection`
states a `pause`, 100 milliseconds unless it states another, the setup disconnects first and
connects again after that pause, since the daemon does not reconnect after a suspend by itself;
it does not by default, and a reconnection beside a `manual` start is refused, since the setup
never connects then. It then rests, so the service manager does not restart it. Every step after the wait is the program `mullvad-configuration`, and where it ends with an
error, as when the daemon cannot reach the API of Mullvad without a network, the setup runs it
again five seconds later and keeps running meanwhile, so the machine logs in with the account of
the file as soon as its network comes up, and a setup without a network never restarts every
second. A second login would register the machine as a further device of the account, so the setup
compares the account number the daemon reports with the one of the file first. It hands the
number to `mullvad account login` through its input, never as an argument, since every process can
read the arguments of another.

Where the machine has a name resolution, its program `resolvconf` is on the path of the daemon,
and the daemon hands it the nameserver of the tunnel as the record
`wg0-mullvad.mullvad`. The directory `/etc/mullvad-vpn`, with the device the login registered and
the settings of the daemon, persists, so a machine whose root is renewed at every boot keeps its
device and never registers a further one.

A new installation renews `/persist` as well, so it would register a further device, and an account
of Mullvad registers five devices at most. Where the setting `device_file` names a file, a secret with
the content of `/etc/mullvad-vpn/device.json` of a logged in machine, `mullvad-daemon-start` places
it before the daemon starts, unless the daemon is already logged in, so the machine remains the same
device across every installation. The key of WireGuard in the file is older than the one Mullvad
knows once the daemon has rotated it, so the setup replaces the key once after such a placement,
with `mullvad tunnel set rotate-key`, before it connects. The activation creates the directories of the daemon,
among them its cache of relays, loads the module `tun`, and installs `mullvad-exclude` as a privileged program. The graphical
program of Mullvad belongs to a person: the role
`flavors.(flavor).applications.network.virtual_private_network` starts it in the session of its
user.

With `lockdown`, no packet leaves the machine outside the tunnel: lockdown mode blocks all traffic
while the daemon is not connected, and the start step `mullvad_early_firewall` runs
`mullvad-daemon --initialize-early-boot-firewall` at every start of the machine, after its
activation and before any service, so the rules of the firewall block the network before the
connection of the network comes up and until the daemon takes them over.

The daemon starts once the machine has a default route, through `mullvad-daemon-start`, and logs
what it does without its messages of debugging, so it never validates its device or asks for the
account while no network exists; until then the early firewall of `lockdown` blocks the network,
so no packet leaves before the daemon takes over. The setup waits for the socket of the daemon,
`/var/run/mullvad-vpn`, before it asks the daemon anything. Its cache in `/var/cache/mullvad-vpn`,
with the relays and the versions it knows, persists beside its device, so every start finds them.

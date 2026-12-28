# Mullvad

The adapter `mullvad` of the port `flavors.(flavor).network.virtual_private_network`: the
daemon of Mullvad as the service `mullvad_daemon`, and the service `mullvad_setup`, which waits
for the daemon, logs in with the account in the secret its setting `account_identifier` states,
which the adapter offers as the secret `mullvad/account_identifier` and reads where the secrets write it, which it
requires, unless the daemon
already knows that account, switches auto-connect on where the `connection.automation` of the port is
`true` and off where it is `false`, the default, switches lockdown mode on where its setting
`lockdown` is true and off where it is false, the default, retains the local network reachable where
the `local_network.access` of the port is `true` and blocks it where it is `false`, and blocks the
kinds of content that `blocked_content` names in the DNS of Mullvad, among `advertisements`,
`trackers`, `malware`, `gambling`, `adult_content` and `social_media`.

Its setting `tunnel.internet_protocol_version_6` is true by default and sends IPv6 through the
tunnel, since the firewall of Mullvad refuses every connection over IPv6 outside the tunnel, so a
host that resolves to an address of IPv6 first stays reachable. Its setting
`tunnel.obfuscation` is `automation` by default, as Mullvad has it, or `wireguard_port`,
`transmission_control_encapsulation`, `shadowsocks`, `quic`, `lightweight_wireguard_obfuscation`,
or `null`, which turns the obfuscation off; the setup always states it. Its settings
`tunnel.quantum_resistance`, `tunnel.traffic_analysis_defense`, which is DAITA, and its settings
of the `relay`, its `location` by its
`country`, `city` and `host`, its `providers`, its `ownership`, `possession` for the relays Mullvad
owns or `rental` for rented ones, and its `multihop` with the location of its `entry`, are none by
default, so the setup leaves each of them to the state of the daemon, and set it where they are
stated.

Where `connection.automation` is `true`, the setup connects. Where its setting `reconnection`
states a `pause`, 100 milliseconds unless it states another, the setup disconnects first and
connects again after that pause, since the daemon does not reconnect after a suspend by itself;
it does not by default, and a reconnection beside a connection without automation is refused, since the setup
never connects then. It then rests, so the service manager does not restart it. After the wait it runs two
programs in turn, and where one ends with an error it runs that one again five seconds later.
`mullvad-configuration` states every setting and connects, which needs no network, so lockdown mode
is on before the machine reaches any network, also at the first start after an installation.
`mullvad-login` logs in, which needs the API of Mullvad, so without a network it alone runs again
until the network comes up, and the daemon connects by itself after the login. A setup without a
network never restarts every second. A second login would register the machine as a further device of the account, so the setup
compares the account number the daemon reports with the one of the file first. It hands the
number to `mullvad account login` through its input, never as an argument, since every process can
read the arguments of another.

Where the machine has a name resolution, the `resolvconf_program` it offers in the channel
`name_resolution` of the interface `linux` is on the path of the daemon,
and the daemon hands it the nameserver of the tunnel as the record
`wg0-mullvad.mullvad`. The directory `/etc/mullvad-vpn`, with the device the login registered and
the settings of the daemon, persists, so a machine whose root is renewed at every boot retains its
device and never registers a further one.

A new installation renews `/persist` as well, so it would register a further device, and an account
of Mullvad registers five devices at most. Where the setting `device` states a secret,
offered as the secret `mullvad/device`, with
the content of `/etc/mullvad-vpn/device.json` of a logged in machine, `mullvad-daemon-start` writes
it before the daemon starts, unless the daemon is already logged in, so the machine remains the same
device across every installation. The key of WireGuard in the file is older than the one Mullvad
knows once the daemon has rotated it, so the setup replaces the key once after such a publication,
with `mullvad tunnel set rotate-key`, right after the login. The activation creates the directories of the daemon,
among them its cache of relays, loads the module `tun`, and installs `mullvad-exclude` as a privileged program. The graphical
program of Mullvad belongs to an account: the role
`flavors.(flavor).applications.network.virtual_private_network` starts it in the session of its
user.

With `lockdown`, no packet leaves the machine outside the tunnel: lockdown mode blocks all traffic
while the daemon is not connected, and an invocation of the phase
`start` runs `mullvad-daemon --initialize-early-boot-firewall` at every start of the machine,
after its activation and before any service, so the rules of the firewall block the network before the
connection of the network comes up and until the daemon takes them over.

A network with a login page, as in a hotel, shows that page only outside the tunnel, so `lockdown`
blocks it. Stopping the daemon does not help, since the rules of the firewall outlive it. Two
commands open the network, `mullvad lockdown-mode set off` and `mullvad disconnect`, and from then
on every packet of the machine leaves outside the tunnel. The setup applies its settings once at
every start and never undoes them later, so the network stays open until `mullvad connect` and
`mullvad lockdown-mode set on`, or the next start of the machine. A network that refuses the tunnel
stays blocked while Mullvad connects, so it needs the same two commands. A program that
`mullvad-exclude` starts leaves outside the tunnel while everything else stays blocked, but it
resolves names only where it asks the name server of the network itself, not the cache of the name
service.

Its setting `package` is the package of Mullvad, `mullvad` by default, with the daemon, the command
and `mullvad-exclude`.

The daemon starts once the machine has a default route, through `mullvad-daemon-start`, and logs
what it does without its messages of debugging, so it never validates its device or asks for the
account while no network exists; until then the early firewall of `lockdown` blocks the network, so
no packet leaves before the daemon takes over. The setup waits for the socket of the daemon,
`/var/run/mullvad-vpn`, before it asks the daemon anything. Its cache in `/var/cache/mullvad-vpn`,
with the relays and the versions it knows, persists beside its device, so every start finds them. It
offers its services in the channel `services`, its programs and files in the channel `root`, and the
directories that persist in the channel `persistence` of the interface `linux`.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.

It offers the probe `mullvad` in the channel `probes`, which expects mullvad-daemon to run.

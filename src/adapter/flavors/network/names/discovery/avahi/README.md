# Avahi

The adapter `avahi` of the port `flavors.(flavor).network.names.discovery`: `avahi-daemon` as
the service `avahi`, which publishes the name of the machine through multicast DNS in the domain
`local` and responds for it on the local network, running as the account `avahi`, beside the group `netdev`, which its policy of the bus names as the
accounts that may change the daemon, and configured
by `/etc/avahi/avahi-daemon.conf`, without limits of resources. The daemon takes the host name of
the kernel, which the identity of the machine sets. It offers its policy in the channel `bus` of the
interface `linux` and opens UDP port 5353 through the channel `firewall`, on every interface, or on each of the `interfaces` of the port alone, which
also become `allow-interfaces`.

The settings of the port become the configuration of the daemon: every kind of `publications`
switches on `publish-addresses`, `publish-domain`, `publish-hinfo` or `publish-workstation`, and
`account_services` the services its accounts announce, `reflection` becomes `enable-reflector`,
the `domains` become `domain-name` and `browse-domains`, and the `protocols` become `use-ipv4` and
`use-ipv6`. Its own setting `point_to_point` is false by default, as avahi has it, and where it is
true the daemon serves interfaces of a point to point link as well, such as a tunnel.

The library `nss-mdns` joins the programs of the generation, so that `/usr/lib` contains
`libnss_mdns4_minimal.so.2`, and the adapter offers the source `mdns4_minimal [NOTFOUND=return]`
in the channel `root` for the line `hosts` of `/etc/nsswitch.conf`, so that a name such as
`machine.local` resolves. The
glibc of nixpkgs loads no module of names from `/usr/lib`, so the adapter offers that library as
one of the `modules` of the channel `name_service`, and the cache of names of its flavor answers
the lookups of every such program with it. Its service is its realization in the channel
`services`.

The daemon starts only once the system bus runs, since it announces itself there at its start. It
requires a selected reader of its channel `bus`, so a flavor with avahi and without a message bus is
an error at `flavors.<flavor>.network.names.discovery.adapters.avahi.realization.bus`. The daemon
has the same library on its path, so its own lookup finds the module of mDNS and it publishes
with the support of NSS. The directory `/etc/avahi/services`, which it reads for the services
it publishes, exists and is empty. The daemon writes its log to its standard error, which the log
of its service retains.

It offers the probe `avahi` in the channel `probes`, which expects avahi-daemon to run.

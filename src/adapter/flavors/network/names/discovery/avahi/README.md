# Avahi

The adapter `avahi` of the port `flavors.(flavor).network.names.discovery`: `avahi-daemon` as
the service `avahi`, which publishes the name of the machine through multicast DNS in the domain
`local` and responds for it on the local network, running as the account `avahi`, beside the group `netdev`, which its policy of the bus names as the
accounts that may change the daemon, and configured
by `/etc/avahi/avahi-daemon.conf`: no domain, no hardware information,
no workstation, no reflector and no limits of resources. The daemon takes the host name of
the kernel, which the identity of the machine sets. It opens UDP port 5353 in the firewall and
hands the bus its policy. Where `publications` names `addresses`, the daemon also publishes the
addresses of the machine, and where it names `account_services`, the services its accounts announce.

The library `nss-mdns` joins the programs of the generation, so that `/usr/lib` contains
`libnss_mdns4_minimal.so.2`, and the adapter hands the generation the source `mdns4_minimal
[NOTFOUND=return]` for the line `hosts` of `/etc/nsswitch.conf`, so that a name such as
`machine.local` resolves. The
glibc of nixpkgs loads no module of names from `/usr/lib`, so the service `name_service_cache`,
`nsncd` with that library on its path, responds to every lookup on `/run/nscd/socket`, which that
glibc queries first.

The daemon starts only once the system bus runs, since it announces itself there at its start, and
it has the same library on its path, so its own lookup finds the module of mDNS and it publishes
with the support of NSS. The directory `/etc/avahi/services`, which it reads for the services
it publishes, exists and is empty. The daemon writes its log to its standard error, which the log
of its service keeps.

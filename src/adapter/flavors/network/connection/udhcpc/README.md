# udhcpc

The adapter `udhcpc` of the port `flavors.(flavor).network.connection`: the client of DHCP of
busybox as the service `udhcpc`, for a small system such as one that lives in memory. At its start
it brings every wired interface up, leaving out every wireless one and the loopback, and runs one
client in the foreground on each, until every client has stopped. The script of a lease sets the
address and the netmask of its interface, replaces the default route by the router of the lease
and writes the nameservers of the lease to `/etc/resolv.conf`, unless that file is a link a
generation manages. A wifi network among `wifi.networks` is an error, since udhcpc joins wired
networks alone, and so is a profile among `ethernet.networks`, since udhcpc joins every wired
network through DHCP without one.

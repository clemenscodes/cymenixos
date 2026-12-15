# udhcpc

The adapter `udhcpc` of the port `flavors.(flavor).network.connection`: the client of DHCP of
busybox as the service `udhcpc`, for a small system such as one that lives in memory, where the
`managed_device_kinds` of the port contain `ethernet`; without it the adapter starts no client. At
its start it brings every wired interface up, leaving out every wireless one and the loopback, and
runs one client in the foreground on each, and looks at the interval of its setting
`discovery.interval`, five seconds by default, for a wired interface that appeared since, such as
one of USB, and starts a client on it as well. A client ends where its interface disappears, so the
service forgets an interface whose client ended, and starts a new client once the interface is back.
A stop of the service stops every client with it, so a restart never leaves a second client on an
interface. The script of a lease sets the address and the netmask of its interface and replaces the
default route by the router of the lease. Where the port has a `name_resolution`, it hands the
nameservers of the lease to its `record.addition` under the name of the interface and removes them
through its `record.removal`
again when the lease ends, so the static nameservers and those of a tunnel stay; without one it
writes them to `/etc/resolv.conf`, unless that file is a link a generation manages. A wifi network
among `wifi.networks`, with its passphrase, is an error, since udhcpc joins wired networks alone and
reads no secret, so it depends on no adapter of the secrets, and so is a profile
among `ethernet.networks`, since udhcpc joins every wired network through DHCP without one, so neither a fixed address nor
a wifi network that yields to the cable can be stated for it. It
offers its service and the invocation of the wake in the phase `shutdown` in the channel
`services`, the invocation of the wake in the phase `transition` in the channel `root`, and the rules of the wake in the channel `devices` of the
interface `linux`.

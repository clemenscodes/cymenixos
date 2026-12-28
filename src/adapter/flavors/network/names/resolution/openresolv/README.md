# Openresolv

The adapter `openresolv` of the port `flavors.(flavor).network.names.resolution`: openresolv writes
`/etc/resolv.conf` from records, one for every source of nameservers. The connection of the flavor
hands it the nameservers of the networks it joins as a record of its own, and a virtual private
network hands it those of its tunnel. Every activation registers the nameservers of the settings as
the record `static` with the metric 1, and removes that record where the settings name no
nameserver.

openresolv lists the records without a metric first, a tunnel such as `wg0` before the others, and
the records with a metric last, so the nameservers of the machine follow those of the network.
`/etc/resolvconf.conf` retains the default order of the loopback interfaces and adds the option
`edns0` to `/etc/resolv.conf`. Its `record.addition` turns every address it receives into a line
`nameserver <address>` and hands them to `resolvconf -a <source>`, and its `record.removal` runs
`resolvconf -f -d <source>`, so no record that is missing is an error. It offers `resolvconf` itself
as the `resolvconf_program` in the channel `name_resolution` of the interface `linux`, for the tools
that call it on their own. It
offers its program, its configuration and the invocation that registers the record in the phase
`transition` as its realization in the channel `root` of the interface `linux`.

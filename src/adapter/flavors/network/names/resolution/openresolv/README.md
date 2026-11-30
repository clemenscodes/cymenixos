# Openresolv

The adapter `openresolv` of the port `flavors.(flavor).network.names.resolution`: openresolv
writes `/etc/resolv.conf` from records, one for every source of nameservers. NetworkManager
hands it the nameservers of the networks it joins as the record `NetworkManager`, and a virtual
private network hands it those of its tunnel. Every activation registers the nameservers of the
settings as the record `static` with the metric 1, and removes that record where the settings name
no nameserver.

openresolv lists the records without a metric first, a tunnel such as `wg0-mullvad` before the
others, and the records with a metric last, so the nameservers of the machine follow those of
the network. `/etc/resolvconf.conf` keeps the default order of the loopback interfaces and adds
the option `edns0` to `/etc/resolv.conf`. The interface names `resolvconf`, the program that
takes a record.

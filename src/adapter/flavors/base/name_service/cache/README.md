# Cache

The port `flavors.(flavor).base.name_service.cache`: the daemon that answers the lookups of names of
accounts, groups and hosts on behalf of every program of the flavor, so a program whose C library
loads no module of the name service switch from the root, as the glibc of nixpkgs loads none
from `/usr/lib`, still reaches every module the flavor has. Its adapter reads the `modules` from
the channel `name_service` of the interface `linux`, the packages whose libraries of the name
service switch the cache loads, such as the module of mDNS that the discovery of names offers there,
while the composition of the root writes `/etc/nsswitch.conf` from the sources it receives. The
cache is its own port, since the root depends on the init and so cannot hand it a service. It loses no module:
every adapter that offers in the channel `name_service` requires a reader of it, so a module that
reaches a flavor without a cache is an error at `<node>.realization.name_service` of its provider,
and no source of `/etc/nsswitch.conf` names a module that no program of nixpkgs could load. A change of its adapter costs an activation.

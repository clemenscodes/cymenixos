# Privilege elevation

The port `flavors.(flavor).security.privilege_elevation`, an `Option`: how an account acts with
the authority of the machine, through a list of adapters its node selects, each a program of the
elevation, side by side. It states no interface. Every
adapter offers in the channel `authorization` of the interface `linux` a realization of
`machine_authority.act`, which names the mechanism of the elevation and the group of each
condition, as the adapter of an engine of containers offers the group of its endpoint. The
authorization makes every account that has the grant `machine_authority.act` a member of the group
of every condition, so no list of administrators exists beside the grants, and the authorization
depends on no elevation.

Its settings `confirmation` state how every program of the elevation confirms an account: its
`retention`, a duration for which an authentication stays valid, and its `attempts`, the number of
tries for a password, each none by default, which leaves the default of the program.
The directories in which a program of the elevation searches the commands it runs are paths of a
system, so an adapter states them in its own settings, such as `search_directories` of `sudo`.

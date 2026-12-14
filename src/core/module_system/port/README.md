# Port

A port is the record of a concept, declared in its directory below `src/adapter`, whose path is its
key: the cost of replacing its adapter, its `adapters`, the `cardinality` of the adapters it takes,
which alone states whether a configuration has to state it, and its `entry`, the noun of one entry by which a configuration names the entries of a port of `multiple`
adapters, or `null` for a single node, the settings of its node, the
settings of its collection beside the entries, its interface, its dependencies and its markers. A
port names no tool and none of its adapters, and it receives nothing from another port: what an
adapter offers the running system goes into a channel of the interface of its system, which the
adapters that need it read.

A port with an entry may state two more fields. `admission`, a `port` without a placeholder and
the name of a `setting` of it whose value is a map, admits only the entries whose names are keys of
that setting in the node of that port, as the preferences admit only the users that
`system.users.accounts` names. `binding`, a `port` with an entry and a `marker`, makes every entry
of the port state the nodes of the ports with that marker below that port, at the same keys, with
every field optional, and binds each of them with the node of every entry of that port: the
preferences of alice state the roles of a flavor, and the role of every flavor is bound with the
entry of alice. Both are `null` unless a port states them.

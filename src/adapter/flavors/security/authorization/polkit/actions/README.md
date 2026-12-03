# Actions

The actions of polkit that realize the actions of a resource. `resource_identities` takes the name
of a resource and the name of its kind and yields, for every action of the kind, the identifiers
of the actions of polkit it allows, or none where polkit governs no action of that resource:
`power` through the actions of logind, each together with the one that acts while other sessions
run, `removable_storage` through those of udisks, `network_connections` through those of
NetworkManager, `time` through those of timedated,
`realtime_scheduling` through those of RealtimeKit, `smart_card` through those of pcsc-lite, and
the service endpoint `hypervisor` through those of libvirt. An action whose service responds to every
caller, `observe` of the connections and of the time, has no action of polkit. `governed_identities`
names every action of polkit the table names, once.

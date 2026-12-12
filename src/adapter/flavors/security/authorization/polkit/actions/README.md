# Actions

The actions of polkit that realize the actions of a resource whose service contributes no
realization yet. `resource_identities` takes the name of the kind of a resource and yields, for
every action of the kind, the identifiers of the actions of polkit it allows, or none where polkit
governs no action of that kind: `power` through the actions of logind, each together with the one
that acts while other sessions run, and `time` through those of timedated. An action whose service
responds to every caller, `observe` of the connections and of the time, has no action of polkit.
`governed_identities` names every action of polkit the table names, once.

The adapter that owns a service realizes the actions of its resource itself, through the
realizations it contributes to the authorization, and the table names none of them: the
connections of the network, the realtime scheduling, the smart cards, the removable storage and
every service endpoint, such as the hypervisor. Every kind the table still names waits for the
adapter of its service to contribute the same realizations, after which the table names nothing.

# Authorization

The port `flavors.(flavor).security.authorization`, an `Option`: what a principal may do while
the flavor runs. Its setting `accounts` gives every account by its name its `roles` and its own
`grants`, and its setting `service_identities` gives every service identity by its name the
`acknowledgement` of the escalations its service needs, the values of `src/core/permission`; it
refuses an action that the kind of a resource lacks and an escalation without its
acknowledgement. It receives `providers`, the derivations whose actions and rules it knows,
`needs`, what the services of the machine need for their service identities, and `realizations`,
how the platform realizes the actions of a resource. It loses no
contribution: a contribution to it in a flavor that states no authorization is a delivery
absence that names the contributor, so a service such as sunshine never runs with its escalations
without the acknowledgement of the operator.

It depends on the factors of `flavors.(flavor).security.authentication.factors.(factor)`, where
the flavor states them, and on the login of `flavors.(flavor).session.login`, whose interface
states whether it knows the active local session. It depends on no privilege elevation: the adapter of
`flavors.(flavor).security.privilege_elevation` contributes its realization of
`machine_authority.act` instead, as the adapter of an endpoint contributes the realizations of its
actions. Its adapter refuses every factor that a
condition `authentication` of a grant names and that is no entry of them, every such factor of a
flavor that states none, and every condition the mechanism it selects cannot enforce.

Its interface states `grants`, every effective grant of the flavor with the description of its
condition and the mechanisms that realize it, which the manifest records.

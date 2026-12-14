# Authorization

The port `flavors.(flavor).security.authorization`, an `Option`: what a principal may do while the
flavor runs. Its setting `accounts` gives every account by its name its `roles` and its own
`grants`, and its setting `service_accounts` gives every service account by its name the
`acknowledgement` of the escalations its service needs, the values of `src/core/permission`; it
refuses an action that the kind of a resource lacks and an escalation without its acknowledgement.
Its adapter reads from the channel `authorization` of the interface `linux` `providers`, the
derivations whose actions and rules it knows, `needs`, what the services of the machine need for
their service accounts, and `realizations`, how the platform realizes the actions of a resource.
It loses no offer: every adapter that offers in that channel requires it, so a value offered in a
flavor that states no authorization is an error at `<node>.realization.authorization` of its
provider, and a service such as a remote desktop never runs with its escalations without the
acknowledgement of the operator.

It depends on the factors of `flavors.(flavor).security.authentication.factors.(factor)`, where the
flavor states them, and on the login of `flavors.(flavor).session.login`, whose interface states
whether it knows the active local session. It depends on no privilege elevation: the adapter of
`flavors.(flavor).security.privilege_elevation` offers its realization of `machine_authority.act`
in the channel `authorization` instead, as the adapter of an endpoint offers the realizations of
its actions. Its adapter refuses every factor that a condition `authentication` of a grant names and
that is no entry of them, every such factor of a flavor that states none, and every condition the
mechanism it selects cannot enforce.

Its interface states `grants`, every effective grant of the flavor with the description of its
condition and the mechanisms that realize it, which the manifest records, and its `mechanism`, the
mechanism a service asks before it admits a message on its bus or its socket, with its `name` and
the conditions it enforces, so a service such as a hypervisor hands the check of its clients to the
authorization without knowing its adapter.

A realization it receives may also name the `action_identities` of a resource, the actions of the
authority that the service of that resource asks, so the adapter of the service states the
actions of its own tool, and the adapter of the authorization knows no service.

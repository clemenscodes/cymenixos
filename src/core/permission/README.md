# Permission

What a principal may do while the machine runs. Every concept is a namespace of its own: a
constructor that its `__functor` calls, and the functions of the concept beside it.

`resource` takes the `name`, the `kind` and the `owner` of a resource, the machine unless it names
another. `resource.kind` takes the `name`, the `actions` and the `escalations` of a kind of
resource, whose actions are a closed set and whose escalations equal the authority of the machine,
and `resource.kind.device_names` names the kinds that are devices of the machine. `resource.kinds`
are the kinds of the general domain with their actions: `audio`, `camera`, `game_controller`,
`smart_card`, `serial_port`, `hardware_virtualization`, `trusted_platform_module`,
`keyboard_configuration`, the profiles and settings a keyboard keeps in itself,
`pointer_configuration`, those of a pointer, `bus_bridge`, a bridge of the universal serial bus to
SPI, I2C and JTAG, and `lighting_controller`, a
controller of lights, and `realtime_scheduling`, the realtime scheduling of the threads of a
process, with `use`, `graphics` with `use` and `capture`, `input_device_creation` with `create`,
`inter_integrated_circuit_bus`, a raw bus of the system board, the memory or a graphics card, with
`use`, `network` with `listen`, `removable_storage` with `mount`, `unmount` and `format`,
`network_connections` with `observe`, `connect` and `configure`, `power` with `suspend`,
`hibernate`, `reboot` and `power_off`, `time` with `observe` and `set`, `service_endpoint` with
`use` and `administer`, `file_tree` with `read`, `write` and `execute`, and `machine_authority`
with `act`, and `input_devices` with `read`. `capture`, `create`, `administer`, `act`, `read` and the
`use` of a bus are escalations: the
capture reaches what every session of the machine shows, the operator's among them, an input
device acts in every session, a read of the input devices reads every keystroke, and a write to a
bus can damage the memory. `resources` are the
resources of the machine of every kind but `file_tree`, and the service endpoints `hypervisor`,
`container_engine`, `bluetooth`, `package_store` and `seat`, the manager of the seats that opens
the devices of the graphics and of the input for the active session. `resource.file_tree` takes the `name`, the `path` and the
`owner` of a tree of files, the one resource whose `path` names where it lives, and every
effective grant states that `resource_path`. Every effective grant also states the owner of its
resource as `resource_owner`, the machine where the resource names none.

`owner.machine` is the machine as an owner and `owner.account` an account by its name. An owner of
the variant `account` names its account, and the machine names none; the specification of
`structures.owner` refuses either with a `variant_field_absence` or a `variant_field_excess`.

`grant` gives a resource and some of its actions under a `condition`; an escalation needs its
`acknowledgement`. `role` is a named bundle of grants, and an `authorization` gives every account
its roles and its own grants, and every service identity the acknowledgement of the escalations
its service needs.

`condition` contains the conditions `presence`, `origin_seat` and `origin_network`, and the
constructors `authentication`, of a policy of factors, `conjunction`, `disjunction` and
`negation`. A condition states nothing beside what its variant takes, and the specification of
`structures.condition` refuses every other value: `presence` and the origins state neither
conditions nor a policy, `authentication` its policy and no conditions, a `negation` exactly one
condition, and a `conjunction` and a `disjunction` at least two conditions and no policy, with a
`variant_field_absence`, a `variant_field_excess` or a `member_count_mismatch` at the field.
`condition.composition` composes a result from every condition, through a composer for every
variant, and groups a conjunction or a disjunction inside another condition, and every policy that
is not a single factor inside another policy, in parentheses; `condition.description` is the text
a person reads, such as `from a seat of the machine and after an authentication through phrase and
token`, `condition.variant_names` the variants of every condition inside one, and
`condition.factor_combination` the combination of factors a stack of authentication needs for a
condition: `conjunction` where every way through the condition that authenticates needs two
factors or more, so the stack requires a factor beside the password, and `alternative` where a
single factor suffices. It counts the fewest factors each condition needs: a factor needs one, a
conjunction the sum of its members, a disjunction its member with the fewest, and a threshold the
sum of its members with the fewest, so a conjunction of two authentications needs both factors,
and a disjunction where one branch authenticates with a single factor lets it suffice. A condition
without an authentication, a negation among them, adds nothing to a conjunction and is no branch
of a disjunction, since the stack is only reached through an authentication. They walk the
condition through its type, so no function recurses.

A `principal` is an `account` or a `service_identity`. `need` states what a principal needs: a
resource and some of its actions. The need of a service identity also states the mechanisms
through which the adapter of its service realizes it, such as a capability, a group, a device rule
or an opening of the firewall, none unless it names some; an adapter of a service contributes it
to the authorization, and it is an effective grant of that service identity with its mechanisms.
The need of an account states its `role_key`, the key of the role of the account that needs it,
such as `flavors.(flavor).session.desktop`, which needs `graphics.use`, and no mechanism, since the
grants of the account realize it, and it is no grant. A need of an account without its role, a
need of an account with mechanisms and a need of a service with a role are a
`variant_field_absence` or a `variant_field_excess` of its specification. The adapter of a role
contributes the needs of its account to the authorization, as the adapter of a service
contributes those of its identity. `need.errors` refuses an action its kind lacks, an
escalation whose service identity has no acknowledgement, at the path of that acknowledgement, and
the need of a service identity of a resource whose owner is not its `grantor`, the machine unless
it names an account, as an `ownership_mismatch`, the same check `errors` applies to a grant, and
for a need of an account every action the kind lacks, as an action absence, and every action
that no effective grant of that account states for that resource, whatever its condition, as a
grant absence at the grants of the account, which names the account, the role and the resource
with the action. Both checks of an action, for a grant and for a need, are one function.

`errors` refuses an action the kind lacks, an escalation without acknowledgement, and a grant of a
resource whose owner is not its `grantor`, the machine unless it names an account: only the owner
of a resource grants it, so the machine grants nothing of the tree of files of alice, and alice
nothing of the machine, each an `ownership_mismatch`. `grant.effective_records` lists every grant
of every account, with the role it comes from, and every need of a service identity, each with its
principal, its resource, its kind, its actions, its condition, its mechanisms and its path.

`mechanism` is how a platform enforces conditions: its `predicates`, the conditions it tests
wherever they appear, and its `requirements`, the conditions it enforces only as a requirement of
the whole grant, the condition itself or a member of conjunctions alone.
`mechanism.enforcement_errors` yields an enforcement absence for every condition of a grant that
the mechanism cannot enforce in its position, such as `presence` through a static group or an
`authentication` inside a disjunction.

`structures.realization` is how a platform realizes some `actions` of a resource by its
`resource_name`, and `structures.work` what the authorization receives: the providers whose actions
and rules it knows, the needs of the service identities and the realizations of the endpoints.
A platform extends the realization with its mechanisms, as Linux does with a group or the messages
of its bus.

`structures.authorization` is the structure of an authorization with its specification, so the
check of a configuration refuses the same errors at the path of the settings, once the value
conforms to the structure. The port `flavors.(flavor).security.authorization` takes it as its
settings and `structures.grant_record` in its interface, an effective grant with the description
of its condition and the mechanisms that realize it.

`factor_errors` yields an entry absence for every factor that a condition `authentication` of a
grant names, however deep in a conjunction, a disjunction or a negation, and that is not among the
names it receives, at the path of the factor below the authorization; it finds the conditions
through the walk of their type.

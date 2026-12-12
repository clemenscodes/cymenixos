# Assembly

The use case `assembly` checks a configuration against a tree, starting at a directory of it, and
turns every node with an adapter into an instance at its path, such as
`flavors.gaming.startup.kernel`. It resolves every dependency to the instances of its port whose
entries agree with those of the dependent on every placeholder both have: `type.adapter` takes
exactly one, `type.option` none or one, `type.list` every one, `type.map` every one under the
names of the entries the dependent lacks, `type.collection` the settings of a collection, the
settings of every entry under its name in `entries` and the interface of every entry with an adapter
under its name in `interfaces`, every entry ordered before the dependent, and `type.reception` the contributions to its port of
every instance that names that port among its receivers and whose entries agree, filled with the
defaults of the reception, under the names of the entries the dependent lacks, so a port of the
machine reads what the roles of every user contribute to the preferences. A contribution reaches
every instance of its receiver whose entries agree the same way, so a contribution of `system`
reaches its receiver in every flavor, unless its `address` names the entries it reaches, and it
arrives filled with the defaults of the reception of its receiver once it meets that reception. A
contribution to a port with `reception.presence = presence.requirement` that reaches no instance of
it is a delivery absence. Every interface an implementation yields reaches its dependents and
`interfaces` filled with the defaults of the interface of its port once it meets that structure, so
an adapter reads an optional field of a dependency without a default of its own.

It refuses a cycle, runs every implementation with the settings of its node, its own settings,
the settings of its collection, the names of its entries, its dependencies, its contributions and
their `contribution_records`, each contribution with the path and the names of the entries of its
contributor, so a receiver names the contributors of two values that collide, collects the errors an implementation yields, such as a policy that names a factor
no entry states, each with its path below the node placed after the path of its instance, and
checks every interface and every contribution, against the structure of the reception of its
receiver and then against every specification of it, so a contribution meets its reception only
where it meets both. An implementation yields a set with a list of `contributions` and a list of
`errors`, and every contribution is a set with a port as its `receiver` and a `value`; anything
else is a type mismatch or a field absence at its place. The interface of an instance is checked
once neither it nor its contributions have errors. An implementation runs only once every instance
it depends on and every contributor it receives from yields such a result without errors, with
contributions that meet their receptions and an interface that meets its structure, so a malformed
value never reaches an implementation, and the errors of an instance that does not run follow
once the errors before it are fixed. Every implementation also receives the manifest, which
follows from the checked configuration alone and never from an interface, so an adapter writes it
into its generation without a second assembly.

The instances of a binding, such as the roles of a flavor bound with the entry of a user at
`preferences.alice.flavors.desktop.applications.terminal`, have the entries of both, so a role
depends on the role of the same flavor and the same user, a port of the machine takes the role of
every user through `type.map` under the name of the user, and a contribution of a role reaches the
port of the machine of its flavor.

It yields `errors`, which come in stages, so an error never hides behind a consequence of an
earlier one, and beside them `configuration_check`, the check of the configuration, the
`interfaces`, the `contributions` and the `instances` by the path of every instance, the
`contribution_records`, every contribution with the path and the names of the entries of its
contributor, the path of its receiver and its value filled with the defaults of the reception, so
a platform realizes the contributions to a port without an adapter, such as the files of a home,
and the `manifest`, every node with an adapter, its path, the names of its entries, its adapter,
the cost of a change of its adapter, `setting_costs`, the cost of a change of every setting by its
name, apart for the `port` and for the `adapter`, and the digest of its settings, those of its
port, of its adapter and of its collection, so a change of a setting of the collection, such as
`default_flavor`, changes the digest of every entry, while a collection that keeps every default
adds nothing to it. Every value but
`errors` and `configuration_check` is
read only where `errors` is empty.

Below a recursion, where a placeholder repeats along the path of an instance, two instances agree
where their names of every placeholder agree in order, the first with the first, as far as both
reach, and where they passed every ancestor directory inside a recursion that their directories
share at the same place, as their `positions` state, so a dependency, a collection and a reception
resolve at the depth of the dependent while a port outside the recursion reaches every depth. The
names of the entries a dependent lacks are the entries of the candidate beyond the occurrences of
each placeholder the dependent has, such as `vault.root` for a port that has neither. An `address`
that names one name of a placeholder reaches the instances whose innermost name of it agrees, and
one that names a list of names reaches the instances whose path of that placeholder is that list.
Every implementation receives `entry_path`, the steps of the path of its instance, beside
`entries`, the innermost name of every placeholder.

A dependency of the type `type.enclosing` resolves to the nearest instance of its port whose path
is a strict prefix of the path of the dependent, or to `null` where there is none or where that
nearest node selects no adapter. That instance is a predecessor of the dependent, so a node never
depends on itself, a sibling or a deeper node through it, and an enclosing node that depends on
the node it encloses is a cycle.

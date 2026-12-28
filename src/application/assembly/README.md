# Assembly

The use case `assembly` checks a configuration against a tree, starting at a directory of it, and
turns every node with an adapter into an instance at its path, such as
`flavors.gaming.startup.kernel`. It resolves every dependency to the instances of its port whose
entries agree with those of the dependent on every placeholder both have: `type.adapter` takes
exactly one, `type.option` none or one, `type.list` every one, `type.map` every one under the
names of the entries the dependent lacks, `type.collection` the settings of a collection, the
settings of every entry under its name in `entries` and the interface of every entry with an adapter
under its name in `interfaces`, every entry ordered before the dependent, and
`type.realizations "<channel>" <structure>` the realizations of every instance whose adapter
states the channel among its `realizations` and whose entries agree, which orders nothing, so a
provider may depend on the interface of its reader. A reader receives a list of `{ path; entry_names; value; }`, one for every value of
every provider in the order of the assembly, each value filled with the defaults of the structure,
so a realization of `system` reaches its reader in every flavor, and a port of the machine reads
what the roles of every user offer in a channel and groups it by the `entry_names` of the offers.
A provider states one value, a list of values, or `{ entries.<entry> = value; }`, where an entry
names the innermost name of a placeholder of the reader, so a provider outside a flavor offers the
flavor `gaming` alone a value of its own. Every interface an implementation yields reaches its
dependents and `interfaces` filled with the defaults of the interface of its port once it meets
that structure, so an adapter reads an optional field of a dependency without a default of its own.

It refuses a cycle, runs every implementation with the settings of its node, its own settings,
the settings of its collection, the names of its entries and its dependencies, collects the errors
an implementation yields, such as a policy that names a factor no entry states, each with its path
below the node written after the path of its instance, and checks every interface against its
structure and every realization a reader reads against the structure of its channel and then
against every specification of it, so a value meets its channel only where it meets both. An
implementation yields a set with an `interface` and a list of `errors`; anything else is a type
mismatch at its location. A value that misses the structure of its channel is an error at
`realization.<channel>.<index>` of its provider, and the reader then reports nothing of its own.
The interface of an instance is checked once it has no errors of its own. An implementation runs
only once every instance it depends on yields such a result without errors and an interface that
meets its structure, so a malformed value never reaches an implementation, and the errors of an
instance that does not run follow once the errors before it are fixed. Every implementation also
receives the manifest and the reference, the description of every node the machine uses with
the instances the configuration states there, which both follow from the checked configuration alone
and never from an interface, so the adapter of the platform writes them into its generation without
a second assembly.

The instances of a binding, such as the roles of a flavor bound with the entry of a user at
`preferences.alice.flavors.desktop.applications.terminal`, have the entries of both, so a role
depends on the role of the same flavor and the same user, a port of the machine takes the role of
every user through `type.map` under the name of the user, and a realization of a role reaches the
readers of its flavor.

It yields `errors`, which come in stages, so an error never hides behind a consequence of an
earlier one, and beside them `configuration_check`, the check of the configuration, the
`interfaces`, the `realizations`, every channel an adapter offers as its implementation states it,
or `null` where it offers none, the `filled_realizations`, every value filled against the
structure of its channel, which a selected reader states or the caller hands over in
`channel_structures`, so a platform reads the values of a channel without an adapter, such as the
files of a home, the `instances` by the path of every instance, and the `manifest`, every node with
an adapter, its path, the names of its entries, its adapter, the cost of a change of its adapter,
`setting_costs`, the cost of a change of every setting by its name, apart for the `port` and for
the `adapter`, and the digest of its settings, those of its port, of its adapter and of its
collection, so a change of a setting of the collection, such as `default_flavor`, changes the
digest of every entry, while a collection that retains every default adds nothing to it. Every value
but `errors` and `configuration_check` is read only where `errors` is empty.

Below a recursion, where a placeholder repeats along the path of an instance, two instances agree
where their names of every placeholder agree in order, the first with the first, as far as both
reach, and where they passed every ancestor directory inside a recursion that their directories
share at the same location, as their `positions` state, so a dependency, a collection and a reader of
a channel resolve at the depth of the dependent while a port outside the recursion reaches every
depth. The names of the entries a dependent lacks are the entries of the candidate beyond the
occurrences of each placeholder the dependent has, such as `vault.root` for a port that has
neither. Every implementation receives `entry_path`, the steps of the path of its instance, beside
`entries`, the innermost name of every placeholder.

A dependency of the type `type.enclosing` resolves to the nearest instance of its port whose path
is a strict prefix of the path of the dependent, or to `null` where there is none or where that
nearest node selects no adapter. That instance is a requirement of the dependent, so a node never
depends on itself, a sibling or a deeper node through it, and an enclosing node that depends on
the node it encloses is a cycle.

The assembly finds the kernel of every flavor by the marker `startup.kernel` of its port and reads
the field `interface` of its interface. Every selected adapter whose `kernel_interfaces` is not
empty and lacks that interface is an error at `kernel_interfaces` of its node; an adapter outside a
flavor is checked against the kernel of every flavor. A realization channel belongs to an interface of the
kernel, so a selected adapter that offers a channel in `realizations`, or reads one through a
dependency on realizations, and states no `kernel_interfaces` is an error at `kernel_interfaces` of
its node.

An adapter that states a channel in `required_realizations` and offers a value there that is not
empty while no selected adapter of its scope reads that channel is an error at
`realization.<channel>` of its node, so a flavor loses no value a provider requires to be read. A
value it offers to an entry, `{ entries.<entry> = value; }`, needs a reader of that entry, so the
accounts a provider of `system` offers the flavor `rescue` are an error where `rescue` has no
reader of the channel.

The assembly of a machine, `machine`, is the use case below it that assembles the roots of a
machine through this assembly.

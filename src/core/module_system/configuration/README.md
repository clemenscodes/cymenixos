# Configuration

The check of a configuration against a tree. A configuration is a set nested by the keys of the
tree. A node states the settings of its port, `adapter`, the name of the adapter it selects among
the adapters beneath its port, `adapters`, the settings of each adapter under its name, and the
keys below it. A collection, the key of a port with an entry, states its settings and its entries
by their names, and a setting of the type `type.entry` names one of them, wherever it is in the
settings of the collection and also where it retains its default. The name of an entry contains no
dot, since the text of the path of an instance joins its keys with dots, so `pools."a.b"` and
`pools.a.b` would be one instance; such a name is an `entry_name_mismatch`, and so is a name the
setting of an admission states. A node of a port whose cardinality is `required` selects its
adapter, and a node that selects none is an `adapter_selection_absence` at its `adapter`. A node of
a port of a list of adapters names every adapter once, and a name it repeats is a
`selection_collision` at its index. A setting of the type `type.selection` names one of the adapters
the node selects, wherever it is in the settings of the port and also where it retains its default.
The settings of a port,
of a collection and of every adapter the node states or selects meet their structure and every
specification of it, so the adapter a node selects is checked even where the node states no
settings for it.

The check starts at the root of the tree and takes `keys` to limit the keys at the root, so a
machine states `system`, `flavors` and `preferences` alone, and a key of the tree that `keys`
leaves out is a key exclusion that names the keys the start admits.

A collection whose port states an `admission` admits only the entries that the setting of the
admission names in the node of its port, and any other entry is an admission absence that names
it. An entry of a port that states a `binding` states the keys below the port of the binding that
lead to a port with the marker of the binding, and any other key there is a marker absence. Such
an entry is checked at its location, every field optional: its keys, the types of its values and
the fields of its structures, never a field it leaves out, a required node or a specification.

For every entry of the port of the binding and every name the admission admits, or every entry the
port states where it states no admission, the check binds the two: it puts the entry over the
entry of the port of the binding with `overlay`, walks the result through the ports with the
marker, and checks it in full at the path of the entry followed by the key of the port of the
binding and its entry, such as `preferences.alice.flavors.desktop`. These errors follow only once
the configuration as stated has none. A node of a port with the marker below the port of the
binding is checked in full at its location in the configuration, since it is the value of every
entry that states none, and it is never an instance by itself; every bound node is, with the
entries of both.

It yields `errors`, `instances`, every node with its path, its entries, its port, its adapter and
its settings filled with their defaults, `collections`, every collection with its settings and the
names of its entries, and `bindings`, the path and the names of the entries of every binding.

A key that names a recursion of its node is checked as the port that recursion names, at its location
in the configuration, so a configuration nests the port as deep as it states the key, and the key
of a recursion is never required. Below a recursion a placeholder repeats: the `entries` of an
instance are the path from the root, `entry_names` retains the innermost name of every placeholder,
`entry_path` lists every step of the path with its `entry` and its `name`, and `positions` states,
for every directory at or below the port a recursion names, the number of entries before the last
passage of the walk through it, which a collection records as well, so the assembly matches nodes
at the same depth. Where nothing recurses, `positions` is empty.

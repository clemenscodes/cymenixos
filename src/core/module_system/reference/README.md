# Reference

The description of a tree as plain data: the offer of the whole tree, which the flake offers as the
page `packages.<system>.reference`, and the reference of a machine, from which `reference.json` of
a generation, its page and `cymenixos explain` read what the machine uses. It reaches `builtins` and the
filling alone.

`type_text` reads a type as text, a nested type from the outside in, such as `list of option of
integer`: a list, a map and an option read as their variant and `of`, an enumeration as `one of`
and its names, a structure as its name, a location of adapters, a collection or an enclosing node as its
variant and the key of its port, and every other type as its variant. The chain of nested types is
walked with `builtins.genericClosure`, so no function recurses.

`setting_records` unfolds a structure of settings into its leaves, a field whose type is a
structure into the fields of that structure, each leaf with its `path`, its `type` as text, its
`default`, the value the filling of the structure with no stated value gives it, and `required`,
true where the filling gives it none, so a field without a default below fields with defaults is
required.

`offer` describes every node of a tree but its root, in the order of their paths: its `key`, its
`path`, its `variant`, its `description`, the text of its README, its `cardinality` and its `cost`
where it is a port, the records of its `settings` and of its `collection`, and its `adapters` in
the order of their names, each with its `name`, its `description`, the records of its `settings`,
the keys of the ports its `dependencies` name, none for a dependency on realizations, which names
no port, and its `realizations`, the channels of the interface of its system it offers.

`machine` takes a tree and the instances of a machine, as the check of its configuration yields
them, and describes only what the machine uses, so a change of a node or an adapter the machine
does not use leaves its reference and its generation alone: every node with an instance and every
scope and port above one, each as the offer describes it, but with only the adapters its instances
select, and its `instances`: every instance of the node with its
`entry_names`, the name of its chosen `adapter`, and the `values` of its settings, each with its
`path`, its `owner`, `port` for a setting of the port and `adapter` for one of the adapter, its
effective `value`, and its `origin`, `default` where the value equals the default of its record and
`configuration` otherwise, a required setting always `configuration`.

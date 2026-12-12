# Error

Every error of the module system is a value: an attribute set whose `variant` names its kind, with
the data of that kind, such as its `path` in the configuration. A check returns its errors as a list
and never throws. The constructors live below their kind: `absence` of a key, a node, an adapter, a
selection, the `selection_absence` of an adapter a port does not select, an adapter selection, the
`adapter_selection_absence` of a node of a required port that selects no adapter, an entry, an admission, a marker, a collection, a dependency, a receiver, a reception, a delivery or a
field, the `field_absence` of a field a structure requires and states no default for, `collision` of a field, an entry, a declaration, a name, a contribution, whose
`contributors` are the paths of the instances that state one item with different values, or a
selection, the `selection_collision` of an adapter a list names twice, `mismatch`
of a type, a declaration, a name or the name of an entry, the `entry_name_mismatch` of an entry
whose name contains a dot, the separator of the keys of instances, and `excess` of a field, the `field_excess` of a field a
structure lacks, or of a dependency, beside
`key_exclusion`, `adapter_placement`, `recursion_placement`, `dependency_shape` and `cycle`. `description` turns an error into the text a
person reads, through `descriptions`, the text of every variant, which a domain extends with its
own, and `prefixed_error` moves an error into a place of a larger configuration, its `path` and its
`paths` below a prefix, such as the place of an instance before an error its implementation yields.
`error_value` is the constructor of every variant, from its name and the names of its fields, which
a domain uses for its own variants, and `name_listing` the text of a list of names, such as `a, b
and c`.

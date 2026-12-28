# Type

The types of values and locations: `text`, `integer`, `boolean`, `derivation`, `list`, `map`,
`opaque`, any value that only its reader interprets, such as a function, `option`, `required_map`, a `map` of the location of the adapters of a port of a list that a
dependency declares when it needs at least one of them, so the assembly reports their absence,
`enumeration`, `file`, a path or a text, which filling turns into a text so that a path lands in the store, a structure from `structure`, `entry`, the name of an entry of a
collection, `selection`, the name of one of the adapters a port of a list of adapters selects, `port`, a port of the tree by its value, such as the port a service depends on,
`adapter`, the location of
exactly one adapter of a port, `collection`, the location of the collection of a port,
`realizations`, the location of the values every selected adapter offers in a channel of the
interface of its system, with the structure of that channel, and `enclosing`, the location of the
nearest instance of a port that encloses the dependent, which is nothing where none does. `errors`
checks a value against a type and returns every error with its path, and `specification_errors`
runs every specification of every structure the walk reaches.

`items` walks a value along its type with `builtins.genericClosure`, so no function recurses, and
yields every value it reaches with its path and its type, and `filled_items` walks the defaults
of a structure as well, so a check reaches a field a value leaves to its default. `composition` composes a result from
the results of the children of every value, read from a table the walk fills, and the record
composes through it; `filled_composition` walks the defaults of a structure as children as well,
and the filling composes through it. `child_names` and `filled_child_names` yield the names of
the fields of a structure in the order of each walk. `finding` describes what a value is, `member` reads a field of a set of keys and yields `null`
for anything else, and
`attribute_set_presence` distinguishes a set of keys from a derivation.

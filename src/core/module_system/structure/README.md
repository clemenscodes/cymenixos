# Structure

A structure is a type with named fields: `structure` called with a name and its fields declares
one, and a value never contains a field its structure lacks. A `field` has its type, its cost and
maybe its default, and `list_field` is the field of a list of the elements it receives, empty by
default, whose change costs an activation, and `option_field` the field of an option of the element it
receives, none by default. `specification` adds a specification to a structure, a
rule over a whole value of it, such as a membership. Where a consumer needs something a structure
lacks, it adds a port or an adapter with settings of its own; no structure is ever extended.

# The cases of the module system

Every case checks that the module system gathers its concepts, and that the concepts it wires
together agree: a port with its cardinality and its structure, an adapter with its errors, a filling
with its types and a type with its errors. The cases of recursion check the fixture of the concept
recursion against the configuration: a port nested at depth 1, 2 and 3, the entries of an
instance as a path in which a placeholder repeats, the innermost names in `entry_names`, the
`positions` of every depth, a key of a recursion that is never required, and errors that name
their full nested path.

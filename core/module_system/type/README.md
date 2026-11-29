# Type

The types of values and places: `text`, `integer`, `boolean`, `derivation`, `list`, `map`,
`option`, `enumeration`, a structure from `structure`, and `adapter`, the place of exactly one
adapter of a port. `errors` checks a value against a type and returns every error with its path.
`items` and `children` walk a value along its type with `builtins.genericClosure`, so no function
recurses; the record and the filling compose their results from the same walk through `composition`.
`specification_errors` runs every specification of every structure the walk reaches.

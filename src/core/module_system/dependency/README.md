# Dependency

The dependencies of a port or an adapter nest by the domain like every other tree: a set without
a `variant` is a level, such as `fonts`, and a type is a place, such as `fonts.text`. `places`
takes the dependencies and yields every place with its `path`, its `name`, the path joined by
dots, which every error of a dependency names, and its `type`. `nesting` takes the dependencies
and a function from the name of a place to its value, and yields the values nested as the
dependencies are, which the implementation of an adapter receives. Both walk with
`builtins.genericClosure` and read the result of every level from a table, so no function
recurses.

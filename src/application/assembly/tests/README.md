# The cases of the use case assembly

Every case assembles a configuration of the fixture of the tree, or a small tree of its own, and
compares its interfaces, its manifest or its errors with its expectation. The cases of the roles
assemble the fixture beside them: a role depends on the role of the same flavor and the same
user, a port of the machine receives the role of every user by its name, a port of a flavor
receives what the roles of every user contribute by the name of the user and a port of `system`
below the names of the flavor and the user, a role that depends on a port which receives its
contributions is a cycle, a contribution record names its contributor, its entries and its
receiver, and the manifest records the entries of every node.
The cases of recursion assemble the fixture of the concept recursion, a subpool nested three times
below volumes: a dependency resolves at the depth of its dependent, a collection and a reception
of a subpool contain its own depth alone, a map outside the recursion names every depth by its full
path, an address reaches the innermost name or the path it lists, and an error names its full
nested path.

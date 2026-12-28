# Tree

The tree of ports, read from the directories that its `walk` reads below `src/adapter`. A directory with
a port is a node at its key, and the key follows from the directory and the entries above it, so
the port `kernel` below `flavors`, whose entry is `flavor`, is at
`flavors.(flavor).startup.kernel`. A directory without a declaration is a scope, an adapter
lives directly beneath its port, in the directory of its name, and a directory that declares a
`recursion` names an ancestor port as a child, which the walk never enters.

The tree yields `ports`, the port records at the paths of their directories, which every
declaration receives to name a port by its value, `nodes`, every port and scope with its key, its
`description`, the text of the `README.md` of its directory or `null`,
its entries, its children, among them every recursion, `ancestors`, the path of the port every
recursion among its children names, by the name of the child, and the adapters beneath it, each
with the `description` of its own directory, and `errors`: an adapter beneath anything but
its port, an adapter whose name differs from its directory, a recursion to a port that is no
ancestor of its directory, a directory named like a key of the
node of its port, a declaration that is neither a port, an adapter, a recursion nor a family, settings of a
collection without an entry, a dependency that is no location of adapters, no collection, no
realizations and no enclosing node, and the errors of the declaration of an adapter, such as a
dependency it states twice.
A directory that declares a `family` is neither a node nor an adapter: the walk never enters it, and
the tree yields every family in `families`, its declaration by the directory of its path.
Neither `ports` nor `nodes` contain a node below a recursion, so both stay finite.

Beside the walk, the tree offers the helpers every reader of its nodes shares: `identifier`, the
directory of a path, `key_text`, the dotted text of a path, `node_keys`, the keys `adapter` and
`adapters` of every node, `port_presence`, whether a node is a port, and `binding_presence`,
whether the port of a node states a binding.

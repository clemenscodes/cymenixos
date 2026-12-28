# The module system

The module system knows no machine. It is the port, the adapter, the cardinality, the structure, the
field, the types of settings and of locations, the realizations, the marker, the cost, the record of
a value and its filling with defaults, the overlay of a value over a base, the table of a list, the
errors, the tree of ports read from directories, the recursion of a port below itself, the
family of what several adapters share, the
reference that describes a tree as plain data, and the check of a configuration against that
tree, as `docs/ARCHITECTURE.md` states. Every concept is a directory of its own, and `default.nix`
gathers them into one value. Its code reaches `builtins` alone.

## Recursive ports

A port is declared once and nests to any depth. A directory below a port, or below a scope inside
it, declares a `recursion` that names an ancestor port by its value, or the port directly above
it, so the port `system.storage.pools.(pool).partitions.(partition).subpool` with the directory
`volumes/subpool` that declares `recursion ports.system.storage.pools.partitions.subpool` lets a
configuration state
`pools.system.partitions.disk.subpool.volumes.vault.subpool.volumes.root.filesystem`. The walk of
the tree never enters a recursion, and the tree and its `ports` stay finite: the node of the port
lists the name among its `children` and the path of the ancestor in `ancestors`. Only a
configuration recurses, as deep as it states the key, and the key of a recursion is never required,
so a configuration ends the recursion where it leaves the key out.

## Families

A directory below a port or a scope that declares a `family` contains what several adapters share,
such as the menu of GRUB. The walk of the tree never enters a family, a family is neither a node
nor an adapter, and the tree offers it in `families` by the directory of its path, where every
adapter that shares it reads it.

Below a recursion a placeholder repeats, and the entries of an instance are a path from the root,
the volumes `vault` and `root` in the example above. `entry_names` retains the innermost name of every
placeholder, `{ pool = "system"; partition = "disk"; volume = "root"; }`, so every adapter that
reads `entries.volume` reads the name of its own volume. `entry_path` is the whole path as a list
of steps, `[ { entry = "pool"; name = "system"; } ... { entry = "volume"; name = "vault"; }
{ entry = "volume"; name = "root"; } ]`, and an implementation receives it beside `entries`. Every
error of a configuration or of an implementation names the full nested path of its location.

An instance or a collection below a recursion also records its `positions`: for every directory of
a recursion it passes, the number of its entries before its last passage through that directory.
The assembly matches a dependent and a candidate in two ways. They agree on every placeholder both
have along the path, the first names with the first, the second with the second, as far as both
reach. And where their directories share an ancestor directory inside a recursion, they passed it
last at the same location, so a dependency resolves at the depth of its dependent: the file system of
`vault.root` reads the volume `vault.root` alone, a subpool reads the volumes of its own depth alone,
and a port outside the recursion, such as `system.storage.mounts`, reads the nodes of every depth.
The names of the entries a dependent lacks, which key a `type.map`, are the entries of the
candidate beyond the occurrences of each placeholder the dependent has, so the mounts above read
`system.disk.vault` and `system.disk.vault.root` apart. A realization offered to an entry,
`{ entries.root = value; }`, reaches every reader whose innermost name of a placeholder is `root`,
at every depth. Where nothing recurses, every rule is the rule of
a tree without recursion.

A port reads the node that encloses it through the dependency `type.enclosing <port>`: the nearest
instance of that port whose path in the configuration contains the path of the dependent, so the
subpool below the volume `vault` reads the subpool that contains `vault`, never itself, a sibling or a
deeper subpool. Where no node of that port encloses the dependent, as for the outermost subpool,
or where the nearest one selects no adapter, the dependency is `null`. Since nothing is a regular
value of it, `type.enclosing` is never wrapped in `type.option`, and the tree refuses that wrapper
as a dependency shape. The enclosing node is a requirement of the dependent, so the assembly
orders it first, and an enclosing node that depends on the node it encloses is a cycle.

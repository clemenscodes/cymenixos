# Configuration constructors

The constructors of the files of a configuration and their resolution, as `docs/ARCHITECTURE.md`
states under "The files of a configuration". `ports` is the constructor of the root and contains a
constructor at the key of every port and every scope of the tree, without its placeholders, which
the flake offers as `lib.<system>.ports`; each yields a record of its node and its value. A port
below a placeholder and its entries share one constructor, and the location of the file tells them
apart. A node of a port with a binding, such as `preferences`, offers the constructors of the
ports it binds below its own key.

`resolution` takes the arguments of the files and the root of a configuration: it imports every
child that is a path, the `default.nix` of its directory, and calls it with those arguments, checks
that the record of every child is the one of its location, and yields the configuration as a plain
value together with every error, each naming the location, the constructor that belongs there and what
it found there instead. Below a placeholder, every member that is no setting of the collection is
an entry. It imports the files of the source alone, so the resolution builds nothing.

A file that states `inclusion = false` retains its settings in the repository and leaves its node out
of the configuration, with every node below it, as if its parent named no such child, so a machine
switches an application off without deleting what it states for it. Where the port of that node is
`required`, the check of the configuration then reports the node as absent.

An entry below a placeholder that states `base_entry`, the name of another entry of the same file,
such as `base_entry = "desktop";` in the flavor `eac`, builds on that entry and states only its
differences. The resolution starts from the resolved base entry, itself built on its own base entry
where it states one, and lays the nodes of the entry over it location by location: a node the entry
states replaces the settings of the node of the base at that location as a whole, a child the entry
does not state stays as the base states it, and a child that states `inclusion = false` leaves the
node of the base out. `base_entry` and `inclusion` belong to the resolution and never reach the
configuration. A base entry that names no entry of the file, or one left out, is an error at
`<entry>.base_entry`, and a cycle of base entries is an error at every entry on it. An error of the
base is reported once, at the base.

A key that names a recursion of its node, such as `subpool` below a volume, takes the constructor
of the port the recursion names, `cymenixos.lib.<system>.ports.system.storage.pools.partitions.subpool`,
at its location, nested as deep as the configuration states it, and any other constructor there is an
error that names the full nested path. The constructors offer no key below a recursion, so `ports`
stays finite.

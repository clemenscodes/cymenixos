# Configuration constructors

The constructors of the files of a configuration and their resolution, as `docs/ARCHITECTURE.md`
states under "The files of a configuration". `settings` is a constructor at the key of every
port and every scope of the tree, without its placeholders, `collections` one at the key of every
port below a placeholder, and `machine` the one of the root; each yields a record of its kind, its
node and its value. A node of a port with a binding, such as `preferences`, offers the constructors
of the ports it binds below its own key. `resolution` takes the arguments of the files and the root
of a configuration: it imports every child that is a path and calls it with those arguments, checks
that the record of every child is the one of its place, and yields the configuration as a plain
value together with every error, each naming the place, the constructor that belongs there and what
it found there instead.

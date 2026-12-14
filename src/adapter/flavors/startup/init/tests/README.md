# The cases of the init

Every case reads the declaration of the port from the tree of the platform or checks a value
against its interface, and compares the outcome with its expectation: its cardinality, its cost, that it
depends on no port, the dependencies of runit on the logging, the userland and the channels
`bootloader`, `logging`, `root`, `services` and `userland`, and its interface with its program, its probe of the kernel restart
and the entries of its generation. A value that must not be expressible shows the error
it yields.

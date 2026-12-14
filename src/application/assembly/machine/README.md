# Machine assembly

The use case `machine_assembly`, the assembly of a machine below `src/application/assembly`,
assembles the configuration of a machine, its roots `system` and `flavors` and the preferences of
its users, `preferences`, against a tree of ports. It checks the tree and the authority of every
port of it first, so an error of the tree is reported once, then the configuration, through the
check the assembly of the machine runs, and yields the outcome of the machine.

# The cases of runit

Every case calls the implementation of the adapter with and without a service, with and without
a log of that service, and with and without a logging, and compares the interface with its probe
of the kernel restart, the dependencies, the channels it reads, the programs, the files, the
directories, the invocations of the phase `transition` that prepare every supervision, the
invocation of the phase `completion` that publishes the services and the errors it yields with its
expectation. Two services whose programs differ never share a supervision. Two cases read the
`finish` of a service, which delays the restart of a service that ended with an error by the delay
the init declares, and one finds no `finish` where the init declares none. Two cases read the
invocations that wait for a dependency, with and without a declared retry, and two read the
termination of stage 3 with and without a declared delay.

The adapter composes the root of its flavor through `root_composition` of the platform, whose own
cases read the programs that composition yields. The cases here load the adapter with a
composition that returns the offers it receives as the entries of the generation, so they read the
work runit adds to the root of its flavor, after every offer of the channel `root`, without
composing a root.

The cases that read the files of a service also load the adapter with a `linkFarm` whose directory
is the list of its entries as JSON, a program of invocations that is the JSON of its name, its
invocations and its handoff, and a `writeShellApplication` whose path begins with the text of its
script, so the cases read the programs of `run` and `check` and the script of `finish` from the
directory of the services without building it.

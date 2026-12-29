# Programs

The port `flavors.(flavor).services.programs.(program)`: a program a machine runs as a service of
its own, beside the services of its adapters. Every entry is a service of the name of its entry:
its `invocations`, which run in their order, its `handoff`, the invocation the program ends in, its
`rescue`, the invocation that runs where an invocation ends with an error, and its `paths`, the paths of data it needs beside those its invocations name, without whose disk it does
not start, and its `output`: `log`,
by default, retains what the program writes in the logging of its flavor, and `console` leaves it on
the console of the init, as the probe of a gate that reports there does.

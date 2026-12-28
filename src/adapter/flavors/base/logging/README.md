# Logging

The port `flavors.(flavor).base.logging`: where the services of a flavor log. It retains the log of
every service in a directory of the system and never on a console. Its interface states the
`recorder`, the invocation that reads the output of a service on its standard input and retains it
in a directory that the init of the flavor appends as its last argument. The init connects every
service that states a log to the recorder, and a service that states none retains none. The
directory below which the log of every service lives is a path of a system, so the port states
none: on Linux, the adapter offers it in the channel `logging` of the interface `linux`, and the
init reads it there.

Its settings are what every logging realizes: the `rotation` of every log, its `size.bytes` and the `count` of old files it
retains, each nothing by default, so the recorder rotates as its program does.

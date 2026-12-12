# Logging

The port `flavors.(flavor).base.logging`: where the services of a flavor log. It keeps the log of
every service in a directory of the system and never on a console. Its interface states the
`recorder`, the invocation that reads the output of a service on its standard input and keeps it
in a directory that the init of the flavor appends as its last argument, and the `directory`,
below which the log of every service lives in the directory of its name. The init connects every
service that states a log to the recorder, and a service that states none keeps none.

Its settings are what every logging realizes: the `directory`, `/var/log` by default, which every
machine has, and the `rotation` of every log, its `size.bytes` and the `count` of old files it
keeps, each nothing by default, so the recorder rotates as its program does.

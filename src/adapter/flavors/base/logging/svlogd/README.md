# Svlogd

The adapter `svlogd` of the port `flavors.(flavor).base.logging`: `svlogd` of runit. Its recorder
is the program `log-recorder`, which receives the directory of a log from the init, writes the
`rotation` of the port into the file `config` of that directory, as `s` with the size in bytes and
`n` with the count of old files, and hands off to `svlogd`, which writes the file `current` there
and rotates it by its size. Where the port declares no rotation, the program removes that file, so
`svlogd` rotates at its own one million bytes and retains its own ten old files, and a rotation that
a machine no longer declares never outlives it.

Its setting `timestamps` states how `svlogd` stamps every line: none, the default, as
`svlogd` itself, stamps none, `tai64n` stamps it with `-t`, `readable_text` with `-tt` in UTC in a
form people read, and `iso_8601_text` with `-ttt` in UTC in the form of ISO 8601. Its setting `directory`, `/var/log` by default, which every machine of Linux
has, is the directory below which the log of every service lives.

It supports the interface `linux` of the kernel and offers its `directory` in the channel
`logging`, which the init of the flavor reads.

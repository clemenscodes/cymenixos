# Shell

The port `flavors.(flavor).applications.remote.shell`, an `Option` and a role of a person: the
clients through which a person opens a shell on other machines, a list of adapters side by side: its
node selects them by their names in `adapter`, such as `adapter = [ "openssh" ];`, and keeps the
settings of each under `adapters.<name>`. The node of a flavor states the clients of every user, and
`preferences.(user).applications.remote.shell` those of one user, whose hosts join the hosts of the
flavor. The setting `hosts` of the node states every machine the person reaches, by the name the
person calls it, each with its `address`, the `account` the person logs in as, the `key_alias` under
which the client knows the key of the host, and its `identity`: the `file` of the key the person
proves itself with, and its `offering`, `inclusion` by default, which offers that identity beside
every other, or `exclusivity`, which offers that identity alone. A host with a `fallback` is reached
at the `address` of the fallback whenever the program of its `condition` exits with success, such as
a program that finds the address of the host unreachable. Its `forwardings.remote` are sockets of
this machine that the host reaches while the person is connected, each with the `host_socket` it
binds on the host and the `local_socket` it leads to here, such as the extra socket of the gpg-agent
of the person, so a program on the host signs with the card plugged into this machine and asks for
its PIN and its touch here.

A host also states its `port`, which the client reaches in place of port 22, its `jump`, a host the
connection passes through first, its `keep_alive.interval`, a duration after which a silent
connection sends a sign of life, and its `forwardings.agent`, `presence` or `absence`, whether the
host reaches the agent of the person. Its `forwardings.keys` state whether the host reaches the
`agent` and the `card` of the keys of the person, each `presence` or `absence`, and the port depends
on `flavors.(flavor).applications.keys.agent` and `flavors.(flavor).applications.keys.card`, whose
`sockets` name the socket of this machine and the directory on the host where it arrives, so no host
states a path of a socket of the keys. The setting `defaults` states the same values, without an
address, the alias of a key and a fallback, for every host, and a host overrides them. The setting
`agent` is the agent that keeps the keys of the person while the person is logged in, absent by
default; a stated agent runs at every login and keeps every key for its `key_lifetime`, a duration,
or until the agent ends where the person states none.

The server through which other machines reach the shell of this machine is the port
`flavors.(flavor).network.remote.shell`.

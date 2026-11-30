# Shell

The port `flavors.(flavor).applications.remote.shell`, an `Option` and a role of a person: the
client through which a person opens a shell on other machines. The node of a flavor is the client
of every user, and `preferences.(user).applications.remote.shell` that of one user, whose hosts
join the hosts of the flavor. Its setting `hosts` states every machine the person reaches, by the
name the person calls it, each with its `address`, the `account` the person logs in as, the
`key_alias` under which the client knows the key of the host, and its `identity`: the `file` of the
key the person proves itself with, and its `offering`, `inclusion` by default, which offers that
identity beside every other, or `exclusivity`, which offers that identity alone. A host with a
`fallback` is reached at the `address` of the fallback whenever the program of its `condition`
exits with success, such as a program that finds the address of the host unreachable.

The server through which other machines reach the shell of this machine is the port
`flavors.(flavor).network.remote.shell`.

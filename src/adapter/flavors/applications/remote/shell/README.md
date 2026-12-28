# Shell

The port `flavors.(flavor).applications.remote.shell`, an `Option` and a role of an account: the
clients through which an account opens a shell on other machines, a list of adapters side by side: its
node selects them by their names in `adapter`, such as `adapter = [ "openssh" ];`, and retains the
settings of each under `adapters.<name>`. The node of a flavor states the clients of every user, and
`preferences.(user).applications.remote.shell` those of one user, whose hosts join the hosts of the
flavor. The setting `hosts` of the node states every machine the account reaches, by the name the
account calls it, each with its `address`, the `account` the account logs in as, the `key_alias` under
which the client knows the key of the host, and its `identity`: the `key` the account proves itself
with, the secret of a private key, such as `key = ./id_ed25519;` beside the setting, and its `exclusivity`, `false` by default, which offers that identity beside
every other, or `true`, which offers that identity alone. A host with a `fallback` is reached
at the `address` of the fallback whenever the program of its `condition` exits with success, such as
a program that finds the address of the host unreachable. Its `forwardings.remote_sockets` are sockets of
this machine that the host reaches while the account is connected, each with the `host_socket` it
binds on the host and the `local_socket` it leads to here, such as a socket of a program of the
account that the host reaches here.

A host also states its `port`, which the client reaches instead of port 22, its `jump`, a host the
connection passes through first, its `keepalive_interval`, a duration after which a silent
connection sends a sign of life, and its `forwardings.agent`, a boolean, whether the
host reaches the agent of the account through the client. Its `forwardings.keys` state whether the
host reaches the `agent` and the `card` of the keys of the account, each a boolean,
and the port depends on every agent of `flavors.(flavor).applications.keys.agent` and every card of
`flavors.(flavor).applications.keys.card`, each a map from the name of an adapter to its interface,
whose `sockets` name the socket of this machine and the directory on the host where it arrives, so
no host states a path of a socket of the keys. The setting `defaults` states the same values,
without an address, the alias of a key and a fallback, for every host, and a host overrides them.

The port starts no agent: the agent that retains the keys of the account while the account is logged
in is the port `flavors.(flavor).applications.keys.agent`.

The server through which other machines reach the shell of this machine is the port
`flavors.(flavor).network.remote.shell`.

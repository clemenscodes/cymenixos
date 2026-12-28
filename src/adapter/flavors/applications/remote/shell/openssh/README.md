# OpenSSH

The adapter `openssh` of the port `flavors.(flavor).applications.remote.shell`: the client
of OpenSSH, the `package` of its settings, `openssh` by default, among the programs of the user,
its directories `.ssh` and `.config/ssh`, which the user alone reads, and its file `.ssh/config`,
with a block `Host` for every host of the node, in the order of their names. A block states the address of the host as `HostName`, the alias of its key as
`HostKeyAlias`, its account as `User` and the path where its identity is written as `IdentityFile`, and an
identity whose `exclusivity` is `true` adds `IdentitiesOnly yes`, so ssh offers that identity
alone. openssh offers the `key` of an identity as a secret of the account in `secrets` of its home,
named by where it is stated: `openssh/hosts/(host)/identity` for a host and `openssh/identity` for
the defaults. The adapter of the secrets that claims it writes it below
the directory of the account, and that path is the `IdentityFile`. A host with a fallback has a block `Match originalhost` before its own, which sets the
address of the fallback as `HostName` whenever the program of its condition exits with success.
The forwarding of the agent of a host is `ForwardAgent`, its port `Port`, its jump `ProxyJump`
and its keepalive `ServerAliveInterval`, in seconds. A host whose `forwardings.keys.agent` or
`forwardings.keys.card` is `true` reaches every agent or every card of the keys of the account
whose interface states `sockets`: for each, in the order of their names, a line `RemoteForward`
binds `/run/user/%i/<forwarding directory>/%L/<socket file>` on the host and leads to
`/run/user/%i/<local socket>` here, both from the `sockets` of the interface of that adapter, so no
host states a path of a socket of the keys. ssh expands `%i` to the identifier of the account and
`%L` to the short name of this machine, the origin under which the host expects it. A key the
host forwards while the flavor has no adapter of its port with sockets is a `concern_absence` with
the path of that forwarding, so a stated forwarding is never lost in silence. Every remote
forwarding of a host follows as a line `RemoteForward <host socket> <local socket>`, the agents
first, then the cards, then the free forwardings in the order the host states them, all after the
other lines of its block. The defaults are a block `Host *` after every host, since ssh retains the first
value it reads, and defaults that state nothing add no block.

The client starts no agent and names no socket of an agent: the agent that retains the keys of the
account is the port `flavors.(flavor).applications.keys.agent`.

Its interface offers `aliases`, the name of every host it states.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.

It depends on the adapters of the secrets of its flavor, `flavors.(flavor).security.secrets`,
as a `required_map`, so a flavor without one is an error at the adapter, whether or not it
states a secret, and it reads the path of a secret from the publication of the adapter of the
secrets that claims it.

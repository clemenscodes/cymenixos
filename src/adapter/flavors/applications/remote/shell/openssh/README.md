# OpenSSH

The adapter `openssh` of the port `flavors.(flavor).applications.remote.shell`: the client
of OpenSSH, the `package` of its settings, `openssh` by default, among the programs of the user,
its directories `.ssh` and `.config/ssh`, which the user alone reads, and its file `.ssh/config`,
with a block `Host` for every host of the node, in the order of their names. A block states the address of the host as `HostName`, the alias of its key as
`HostKeyAlias`, its account as `User` and the file of its identity as `IdentityFile`, and an
identity whose offering is `exclusivity` adds `IdentitiesOnly yes`, so ssh offers that identity
alone. A host with a fallback has a block `Match originalhost` before its own, which sets the
address of the fallback as `HostName` whenever the program of its condition exits with success.
The forwarding of the agent of a host is `ForwardAgent`, its port `Port`, its jump `ProxyJump`
and its keep alive `ServerAliveInterval`, in seconds. A host whose `forwardings.keys.agent` or
`forwardings.keys.card` is `presence` reaches the agent or the card of the keys of the person,
where the flavor has them: a line `RemoteForward` binds
`/run/user/%i/<forwarding directory>/%L/<socket file>` on the host and leads to
`/run/user/%i/<local socket>` here, both from the `sockets` of the interface of that port, so no
host states a path of a socket of the keys. ssh expands `%i` to the identifier of the account and
`%L` to the short name of this machine, the origin under which the host expects it. A key the
host forwards while the flavor has no adapter of its port is a `concern_absence` with the path of
that forwarding, so a stated forwarding is never lost in silence. Every remote
forwarding of a host follows as a line `RemoteForward <host socket> <local socket>`, the agent
first, then the card, then the free forwardings in the order the host states them, all after the
other lines of its block. The defaults are a block `Host *` after every host, since ssh keeps the first
value it reads, and defaults that state nothing add no block.

A stated agent is the agent of OpenSSH, a service of the user at `$XDG_RUNTIME_DIR/ssh-agent`,
which `SSH_AUTH_SOCK` names for every session of the user as `${XDG_RUNTIME_DIR}/ssh-agent`, the
form pam_env expands; its key lifetime reaches `ssh-agent -t` in seconds, and the service removes
a socket a previous agent left before the agent starts, so the service manager can start it
again. Without an agent the adapter starts none and names no socket.

Its interface offers `aliases`, the name of every host it states.

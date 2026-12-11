# OpenSSH

The adapter `openssh` of the port `flavors.(flavor).applications.remote.shell`: the client
of OpenSSH among the programs of the user, its directories `.ssh` and `.config/ssh`, which the user
alone reads, and its file `.ssh/config`, with a block `Host` for every host of the node, in the
order of their names. A block states the address of the host as `HostName`, the alias of its key as
`HostKeyAlias`, its account as `User` and the file of its identity as `IdentityFile`, and an
identity whose offering is `exclusivity` adds `IdentitiesOnly yes`, so ssh offers that identity
alone. A host with a fallback has a block `Match originalhost` before its own, which sets the
address of the fallback as `HostName` whenever the program of its condition exits with success.
Every remote forwarding of a host is a line `RemoteForward <host socket> <local socket>` of its
block, after its other lines, in the order the host states them.

The agent of OpenSSH is a service of the user at `$XDG_RUNTIME_DIR/ssh-agent`, which
`SSH_AUTH_SOCK` names for every session of the user as `${XDG_RUNTIME_DIR}/ssh-agent`, the form
pam_env expands; the service removes a socket a previous agent left before the agent starts, so
the service manager can start it again.

Its interface offers `aliases`, the name of every host it states, so the agent of the keys and the
card reach the machines of the person without a list of their own.

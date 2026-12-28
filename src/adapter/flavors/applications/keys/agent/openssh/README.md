# OpenSSH

The adapter `openssh` of the port `flavors.(flavor).applications.keys.agent`: the agent of
OpenSSH, which retains the keys an account proves itself with over SSH while the account is logged in.
The `package` of its settings, `openssh` by default, joins the programs of the user, so `ssh-add`
reaches the agent, and the agent runs as a service of the user at every login on the socket
`$XDG_RUNTIME_DIR/ssh-agent`, which `SSH_AUTH_SOCK` names for every session of the user as
`${XDG_RUNTIME_DIR}/ssh-agent`, the form pam_env expands. The service removes a socket a previous
agent left before the agent starts, so the service manager can start it again.

Its setting `key_lifetime`, a duration, reaches `ssh-agent -t` in seconds, so the agent forgets
every key once that time has passed; without it the agent retains every key until it ends.

The agent signs and encrypts nothing for another role and arrives on a host through the forwarding
of the agent of the remote shell, so its interface offers neither `programs` nor `sockets`. It
states in `default_selection` whether the setting `default_agent` of the node names it.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.

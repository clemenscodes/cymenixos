# The cases of the agent of OpenSSH

A machine whose agent of the keys is `openssh` assembles, installs OpenSSH, starts `ssh-agent` at
the first login of its user, without a lifetime or with the key lifetime of its settings in
seconds, and names the socket of the agent in `SSH_AUTH_SOCK` for every session. Its interface
offers no program and no socket to other roles, and it is the default agent only where the node
names it.

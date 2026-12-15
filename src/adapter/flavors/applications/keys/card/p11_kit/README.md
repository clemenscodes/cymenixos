# p11-kit

The adapter `p11_kit` of the port `flavors.(flavor).applications.keys.card`: the service
`card_server` of every login runs `p11-kit server` over the tokens the `token` of the node matches,
or over every token, `pkcs11:`, where the node names none, on the socket `/run/user/<id>/p11-kit/pkcs11`, so a program reaches the card plugged into this
machine through `p11-kit-client.so` with `P11_KIT_SERVER_ADDRESS`. The server loads the module of
PKCS#11 that the first hardware token of the flavor offers in its interface, by the order of their
names, so the server names no token itself. Its setting `provider` is the path
of a module that wins over it; with neither, the server loads the modules p11-kit registers. Every machine forwards that
socket over SSH onto the plain path `/run/user/<id>/p11-kit-remote/<machine>/pkcs11` of every other
machine, as it forwards the agent of the keys. The machines that forward their card to this one are
the `origins` of the setting `forwardings` of the port, so a machine joins every race of the cards
once the account names it as an origin, and the interface offers the `sockets`, `p11-kit/pkcs11` as
the `local_path` socket and `p11-kit-remote` as the `forwarding_directory`, and the service
`card_forwarded_directories` of every login creates the directory of each, since sshd binds a
forwarded socket only into a directory that exists. The signature of the boot signs through the
card plugged into this machine first and otherwise through the first forwarded card that answers,
and the card asks for its touch where it is plugged in.

It supports the interface `linux` of the system and offers its realization in the channel `home` of
that interface.

Its setting `server_scope` states who runs the server: `account`, the default, the service
`card_server` of every login as above, or `machine`, the same server as a service of the machine in
the channel `services`, run as root on `/run/user/0/p11-kit/pkcs11`, and no service of a login, for
a machine on which no account logs in, such as the system in memory of a deployment, whose client
reaches the card plugged into that machine through that socket.

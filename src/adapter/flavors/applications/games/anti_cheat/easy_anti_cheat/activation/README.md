# Activation

The program `socket-activation` of the repository `runit-socket-activation`, built from `source`,
which starts the service of Easy Anti-Cheat on demand, as the service of the init of the flavor. It
listens on the abstract socket `@easyanticheat_eos` of the type `SOCK_SEQPACKET`, the socket the
game connects to. Once a connection waits, it starts the program it receives, with the socket as
the descriptor 3, `LISTEN_FDS=1`, `LISTEN_PID` set to the identifier of that program,
`LISTEN_FDNAMES=easyanticheat_eos.socket` and every `--variable` it receives, here
`EAC_MODE_SERVICE=1`, so the service accepts the waiting game and every later one on that socket. It
waits until the service ends, as it does once the game ends, and listens again. After a service
that ends with an error or by a signal, it waits one second, so a service that cannot start never
restarts in a tight loop. The service receives the signal `SIGTERM` once the program ends, so a
stop of the init never leaves the service running.

The repository checks the program end to end, a game served twice through the real socket and the
real library, and its tests, `clippy` and `rustfmt`; this derivation builds the crate
`activation_presentation_command_line` of its commit with the hash of its vendored crates.

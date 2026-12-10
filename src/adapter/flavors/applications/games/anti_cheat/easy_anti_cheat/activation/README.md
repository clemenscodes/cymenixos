# Activation

The program `easy-anti-cheat-activation`, written for CymenixOS in `activation.c`, which starts the
service of Easy Anti-Cheat on demand, as the service of the init of the flavor. It listens on the
abstract socket `@easyanticheat_eos` of the type `SOCK_SEQPACKET`, the socket the game connects
to. Once a connection waits, it starts the program it receives as its single argument, with the
socket as the descriptor 3, `LISTEN_FDS=1`, `LISTEN_PID` set to the identifier of that program,
`LISTEN_FDNAMES=easyanticheat_eos.socket` and `EAC_MODE_SERVICE=1`, so the service accepts the
waiting game and every later one on that socket. It waits until the service ends, as it does once
the game ends, and listens again. After a service that ends with an error, it waits one second, so
a service that cannot start never restarts in a tight loop. The service receives the signal
`SIGTERM` once the program ends, so a stop of the init never leaves the service running.

Its build checks the program end to end with `check.c`, which plays the service and the game:
started on demand, the service finds the environment of socket activation and accepts the connection
of the game on the descriptor 3 and responds, and a second connection after that service ended
starts the service anew. A program that fails is never built.

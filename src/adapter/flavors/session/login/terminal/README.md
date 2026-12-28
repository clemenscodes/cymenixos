# The terminal login

The family `terminal` beside the adapters of `flavors.(flavor).session.login`, which every
adapter that shares it reads from
`cymenixos.tree.families."flavors/session/login/terminal"`: the login on a terminal that
`agetty` and `elogind` share, the `service` of a terminal, `getty-<terminal>`, which runs `agetty` with the login
program of shadow at 115200, 38400 or 9600 baud, as a terminal of type `vt100` on a serial line
`ttyS*` and of type `linux` on every other, and the `authentication_service` `login`, which accepts
an empty password and retains the record of the login. The platform hands it to the declarations as
`platform.terminal_login`, a function of the core and the packages of the adapter that calls it.

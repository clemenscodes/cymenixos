# The terminal login

The login on a terminal that every adapter of the login of a flavor shares, `agetty` and
`elogind`: the `service` of a terminal, `getty-<terminal>`, which runs `agetty` with the login
program of shadow at 115200, 38400 or 9600 baud, as a terminal of type `vt100` on a serial line
`ttyS*` and of type `linux` on every other, and the `authentication_service` `login`, which accepts
an empty password and keeps the record of the login. The platform hands it to the declarations as
`platform.terminal_login`, a function of the core and the packages of the adapter that calls it.

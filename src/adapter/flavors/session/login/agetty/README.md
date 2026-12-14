# Agetty

The adapter `agetty` of the port `flavors.(flavor).session.login`: a service of `agetty` of
util-linux for every terminal, of the type `vt100` for a serial terminal and `linux` for every
other, whose login is `login` of shadow, authenticated through the service `login` of the purpose
`console_login`, which accepts an empty password and records every login. Its setting `terminals`
names the terminals of Linux it serves, `tty1` by default, such as the serial console `ttyS0`.

It states no actions of a session and no presence: a login on a console knows no session it could
lock and no session that is active at a seat, so an adapter that needs either depends on a login
that states them. Nothing of agetty reacts to the lid, to a key or to the idle state, so the `actions` of the
port are an error at `actions` wherever they are stated. It manages no seat, so a graphical session of the flavor reaches its devices
through the port `flavors.(flavor).session.seat`, such as its adapter `seatd`.

The service of every terminal and the service `login` of the authentication are the terminal login
family `terminal` beside it, `cymenixos.tree.families."flavors/session/login/terminal"`,
which `elogind` runs as well. The adapter offers
them as its realization in the channels `services` and `authentication` of the interface linux.

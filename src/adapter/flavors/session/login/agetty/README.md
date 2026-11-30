# Agetty

The adapter `agetty` of the port `flavors.(flavor).session.login`: a service of `agetty` of
util-linux for every terminal, of the type `vt100` for a serial terminal and `linux` for every
other, whose login is `login` of shadow, authenticated through the service `login`, which accepts
an empty password and records every login.

It states no actions of a session and no presence: a login on a console knows no session it could
lock and no session that is active at a seat, so an adapter that needs either depends on a login
that states them.

The service of every terminal and the service `login` of the authentication are the terminal login
of the platform, `platform.terminal_login`, which `elogind` runs as well.

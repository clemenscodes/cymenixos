# Preferences

A step of the check `software`: the generation of a machine of the platform Linux whose flavor `console` states kitty as the terminal
of every user, elogind as its login, dbus as its message bus, polkit as its authorization and
runit as its account services, with alice and bob as its users, and whose preferences state
the socket of the remote control of kitty and the agent of keys gnupg for alice alone. Two program
services of the machine wait until elogind responds and then log alice
in on `tty2` and bob on `tty3` through agetty, so each has a session. A third program service
probes that the file of kitty is in the home of alice, that it belongs to her, and that it listens
on her socket, which wins over the socket of the flavor, then that the agent of her keys runs as
her, and that once the session bus of bob runs, his session has no service of that agent, and it
reports each on the serial console. The step fails unless the console states all five within 20
seconds from the start of its boot.

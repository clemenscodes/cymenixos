# Hypridle

The adapter `hypridle` of the role `flavors.(flavor).session.desktop.lock.idle`: hypridle,
which runs once, as the service `hypridle` of the graphical session of its user, and never as a
start command of the desktop. `.config/hypr/hypridle.conf` in the home of its user locks through
the command of the lock screen when the login requests a lock, and through the action `lock`
of the login before every sleep. After the `timeout` of the node, 3000 seconds by default,
it warns at half of it, dims the display shortly after, warns again before the end, locks the
session at its end, switches the display off 30 seconds later, and suspends the machine at
twice the timeout unless a player plays.

It locks and suspends through the actions `lock` and `suspension` of the interface of
`flavors.(flavor).session.login` alone, and never through a tool of the login, so a login
without actions is an error of this adapter. A timeout under 62 seconds is an error as well,
since the first warning comes 30 seconds before half of the timeout and needs a positive time.

Its text in the format of its tool is in `foreign_code` beside this file: `hypridle.conf`.

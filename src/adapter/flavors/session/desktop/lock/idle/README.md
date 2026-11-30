# Idle

The port `flavors.(flavor).session.desktop.lock.idle`: the timer that dims, locks and suspends the
session once nobody uses it. Its `timeout` states in `seconds` the time without input after which
the session locks, 3000 by default.

It depends on `flavors.(flavor).session.login`, through whose actions it locks the session and
suspends the machine, and never through a tool of the login, and on the lock screen,
`flavors.(flavor).session.desktop.lock.screen`, whose command it runs when the login requests a
lock.

# Greetd

The adapter `greetd` of the port `flavors.(flavor).display.manager`: greetd on its virtual
`terminal`, 1 by default, which greets with its `greeting_command`, `tuigreet` by default, as the
account `greeter`, lists the sessions below `/usr/share/wayland-sessions`, and authenticates
through the service `greetd`. In every activation, at a start as at a switch, it creates `/var/cache/tuigreet` for
the greeter, where `--remember` keeps the last account and its session. Where the port states an `automatic_login`, greetd starts the
`command` of its `session` for its `account` once without a greeting, as its initial session. It
starts its initial session once alone, so a `repetition` of `repeated_login` is an error at
`automatic_login.repetition`. Where its flavor has a seat,
`flavors.(flavor).session.seat`, its service starts only once the service of the seat is ready, so
no session starts before the manager of its devices, and where its flavor has a login, its service
starts only once the services of the login are ready, so the stack of authentication registers the
session with a login that answers.

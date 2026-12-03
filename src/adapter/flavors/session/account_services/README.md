# Account services

The port `flavors.(flavor).session.account_services`: the service manager of every account while
it has a session. It creates the tree of the services of an account at its first login and stops
it at its last logout. It receives the `services` that the adapters of the machine start for every
account, each a name and an invocation: `services.login`, which start at its first login, and
`services.graphical_session`, which start only once the graphical session of the account runs, so
they run in its environment.

It also reads the home of every user of its flavor, through a dependency of the place
`type.reception` on the port `preferences`, and starts for every user exactly the services that
the roles of that user name in `session.services`, the same two kinds, and never for another
account. No port that contributes to the preferences depends on the account services, so the roles
of every user come before them.

The program that starts the services of the graphical session is a contribution of its adapter
to the hierarchy, `graphical_session_programs`, which the program of the hierarchy at the fixed
path of the platform, `cymenixos.linux.paths.graphical_session_program`, runs once a graphical session has
started; a flavor without account services runs a program there that does nothing. The port depends on the login of its flavor, which states whether it creates the runtime
directories of the accounts.

Its interface states `service_directories`, the directory of the services of every user of its
flavor by the name of the user, so the generation of the home of every user links its own as
`services`, the home of the machine and every home an account owns alike.

# Home

The home of a user in a flavor on the platform Linux, built from the values that the roles of that
user offer in the channel `home`. It takes the name of the user and the `offers` of that user, each
with the path of its provider, its entry names and its value, and yields the generation of
the home, its `entries`, its `profile`, the `invocations` of its activation, its `errors`,
and its `session_environment`, the text of the variables of the sessions of the user.

Every managed path of the home is an entry of the kinds `directory`, `link` and `file`, as
"Managed entries" in `docs/ARCHITECTURE.md` describes them, at its path below the home of the user,
`/home/<name>`: every offered directory with its mode, every offered link, the link of the
profile at `.local/state/cymenixos/profile`, and every offered file as a real copy with its
mode, which the user can edit. The generation of the home also contains the file `environment`,
which states every variable of the sessions of the user as a line of a shell,
`export NAME="value"` for every name, merged by the session environment of the platform: two
different values of a single valued variable are a collision that names both roles, a variable
whose roles state a `separator` joins their values with it in their order, and a backslash, a
quote or a backtick of a value is escaped. A value names another variable as `${NAME}`, such as
`${XDG_RUNTIME_DIR}/ssh-agent`, which the shell expands when it reads the file, and a role states
the home as an absolute path, never as `$HOME`. The profile is one environment of every program
the roles of the user offer, without the units of systemd that packages bring below
`lib/systemd`, `share/systemd` and `etc/systemd`. Where the account services of its flavor name a directory of
the services of the user, the generation links it as `services`, so the services of the user
follow the generation of the home the user runs.

The generation of the home contains `configuration.json`, which records every managed path of the
home in the format of the entries of a generation, the `profile`, the file `environment`, and the
program `activation`, which places the entries with the rights of whoever runs it. Its first
invocation hands the record to `cymenixos place` together with the state directory of the home,
`.local/state/cymenixos`: the program replaces every managed path completely, whatever the user
changed by hand, writes every file beside its path and renames it over the path, so no file of
the home is ever half written, removes every link and every file that the record of the previous
placement in the state directory names and this home no longer states, keeps every directory,
since its content is state, and keeps the record for the next placement. The program then runs
every invocation the roles offer in `activation`, in the order the roles offer them, after the
placement. The platform places the generation at `homes/<name>` of the generation of its flavor,
the home of the machine, and builds it for a configuration an account owns through `account`.

`cymenixos home` runs the program `activation` with the rights of the account and keeps, in the
state directory, the link `home` to the generation it placed last, whose `environment` the file
`/etc/profile` of the root of the flavor reads for every login shell of the account and only where
the account owns its home, so root never reads a file an account can change. The adapter of
`system.users` runs `cymenixos home activate` with the home of the machine at every activation
and at every switch of the machine, and the account runs `cymenixos home switch` and
`cymenixos home roll-back` itself, without privilege, to choose a generation of its own.

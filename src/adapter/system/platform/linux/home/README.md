# Home

The entries of the home of a user in a flavor on the platform Linux, built from the values that
the roles of that user offer in the channel `home`. It takes the name of the user and the `offers`
of that user, each with the path of its provider, its entry names and its value, and yields its
`entries`, the program `activation` of the invocations its roles offer, null where they offer
none, its `errors` and its `session_environment`, the text of the variables of the sessions of the
user. There is no home of its own beside the system: the root composition takes these entries into
the `configuration.json` of the generation, and the activation places them with the rights of the
account.

Every managed path of the home is an entry of the kinds `directory`, `link` and `file`, as
"Managed entries" in `docs/ARCHITECTURE.md` describes them, at its path below the home of the user,
`/home/<name>`: every offered directory with its mode, every offered link, and every offered file
as a real copy with its mode, which the user can edit. A home has no programs of its own: the
programs its roles offer are programs of the machine in `/usr/bin` and `/usr/share`.

The variables of the sessions of the user are one file, `export NAME="value"` for every name,
merged by the session environment of the platform: two different values of a single valued
variable are a collision that names both roles, a variable whose roles state a `separator` joins
their values with it in their order, and a backslash, a quote or a backtick of a value is escaped.
A value names another variable as `${NAME}`, such as `${XDG_RUNTIME_DIR}/ssh-agent`, which the
shell expands when it reads the file, and a role states the home as an absolute path, never as
`$HOME`. Where a role offers anything for the home, the file is the entry `.profile`, which every login through `/bin/sh` reads, such as
the session that greetd starts and the session of the services of the account, and an entry at
every `session.environment_path` a role offers, the path its shell reads, such as
`.config/zsh/environment` of zsh.

The root composition runs the program `activation` of every user through `setpriv` with the
rights of that user, after the transition of the machine.

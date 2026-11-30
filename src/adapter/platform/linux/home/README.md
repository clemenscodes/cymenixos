# Home

The home of a user in a flavor on the platform Linux, built from the contributions the roles of
that user make to the port `preferences`. It takes the name of the user and the records of those
contributions, each with the path of its contributor and its value, and yields the generation of
the home, its `entries`, its `profile`, its `plan`, its `errors`,
and its `session_environment`, the text of the variables of the sessions of the user.

Every managed path of the home is an entry of the kinds `directory`, `link` and `file`, as
"Managed entries" in `docs/ARCHITECTURE.md` describes them, at its path below the home of the user,
`/home/<name>`: every contributed directory with its mode, every contributed link, the link of the
profile at `.local/state/cymenixos/profile`, every contributed file as a real copy with its mode,
which the user can edit, and the file `.local/state/cymenixos/environment`, which states every
variable of the sessions of the user in the syntax of `pam_env.conf`, a line `NAME DEFAULT="value"`
for every name, merged by the session environment of the platform: two different values of a
single valued variable are a collision that names both roles, a variable whose roles state a
`separator` joins their values with it in
their order, and a backslash or a quote of a value is escaped. A value names another variable as
`${NAME}`, such as `${XDG_RUNTIME_DIR}/ssh-agent`,
which the stack of the session expands when it reads the file, and a role states the home as an
absolute path, never as `$HOME`. The profile is one environment of
every program the roles of the user contribute.

The generation of the home contains `configuration.json`, which records every managed path of the
home in the format of the entries of a generation, the `profile`, and the plan `activation`, which
places the entries with the rights of whoever follows it. Its step `placement` hands the record to
`cymenixos place` together with the state directory of the home, `.local/state/cymenixos`: the
program replaces every managed path completely, whatever the user changed by hand, writes every
file beside its path and renames it over the path, so no file of the home is ever half written,
removes every link and every file that the record of the previous placement in the state
directory names and this home no longer states, keeps every directory, since its content is state,
and keeps the record for the next placement. The plan then follows every step the roles contribute
to `activation.steps`, each after `placement` and after the steps it names. The platform places the
generation at `homes/<name>` of the generation of its flavor, and the adapter of `system.users`
follows the plan with the rights of the user at every activation and at every switch.

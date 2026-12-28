# Sudo

The adapter `sudo` of the port `flavors.(flavor).security.privilege_elevation`: `sudo` and
`sudoedit` as privileged programs at `/usr/bin/sudo` and `/usr/bin/sudoedit`, its PAM services
`sudo` and `sudo-conjunction`, and the real file `/etc/sudoers`, readable by root and its group
alone.

It offers in the channel `authorization` of the interface `linux` the realization of
`machine_authority.act` through an elevation: the mechanism `sudo`, which enforces an
`authentication` that the whole grant requires, through its services of the stack, and tests no
other condition, so a grant of `machine_authority.act` whose condition names `presence`,
`origin_seat` or `origin_network` is an enforcement absence that names sudo, and the group of each
condition. The setting `groups` names them: `confirmation`, `wheel` by default, whose members run
every command as every account once they authenticate through the service `sudo`, with the
password or a factor that suffices instead of it, `conjunction`, `sudo_conjunction` by default,
whose members authenticate through the service `sudo-conjunction`, which requires every factor
that applies to it beside the password, and `passage`, `sudo_passage` by default, whose members
run them without, and the machine has all three groups. The authorization makes every account
that has the grant `machine_authority.act` a member of one of them: of the group `conjunction`
where its condition names an `authentication` whose policy requires two factors or more, of the
group `confirmation` where it names another `authentication`, and of the group `passage` where it
names none. The adapter states no interface beside its realization. It offers its services of PAM
in the channel `authentication`, its programs and files in the channel `root`, and `SUDO_UID`, the
variable in which sudo hands a program the identifier of the account that asked, as its
`identifier_variable` in the channel `elevation`. It requires a
selected reader of its channels `authorization` and `authentication`, so a flavor with sudo and
without an authorization is an error at
`flavors.<flavor>.security.privilege_elevation.adapters.sudo.realization.authorization`, and one
without an authentication stack an error at its `realization.authentication`.

The sudoers always allow root and the members of the three groups to run every command as every
account, with the environment they choose, and name the service `sudo-conjunction` for the
members of the group `conjunction`. The adapter takes no rule of its own: who acts with the
authority of the machine is the grant `machine_authority.act` alone, so no line of the sudoers
reaches past the grants.

Below the rules, sudo shows its lecture as its setting `lecture` states: `first_elevation` by
default, as sudo does, `every_elevation`, or `null`, which never shows it. It retains
`TERMINFO_DIRS` and `TERMINFO` for root and the members of the three groups alone, so a terminal
whose description lives outside the system goes on working under sudo. The `confirmation` of the
port becomes `timestamp_timeout`, its `retention` in minutes, and `passwd_tries`, its `attempts`,
where the port states them.
Its own settings state the rest, each none by default, which leaves the default of sudo:
`search_directories`, the directories in which sudo searches the commands it runs, instead of
the path of the account, become `secure_path`, `prompt.timeout` becomes `passwd_timeout`, in
minutes, `timestamp.scope` becomes `timestamp_type`, `terminal`, `parent_process`, `account` or
`kernel`, and `logging.file` becomes `logfile`.

It hands the command `cymenixos` of the machine `/usr/bin/sudo` as `ELEVATION_PROGRAM`, through
which an account switches or boots a generation without being root, so a machine that chooses no
elevation has a command that says so instead of calling a sudo it lacks.

It offers the probe `elevation` in the channel `probes`, which expects sudo to run a command of every member of the group `passage` as root without a password.

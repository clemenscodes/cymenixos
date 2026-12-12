# Sudo

The adapter `sudo` of the port `flavors.(flavor).security.privilege_elevation`: `sudo` and
`sudoedit` as privileged programs at `/usr/bin/sudo` and `/usr/bin/sudoedit`, its PAM services
`sudo` and `sudo-conjunction`, and the real file `/etc/sudoers`, readable by root and its group
alone.

It contributes to `flavors.(flavor).security.authorization` the realization of
`machine_authority.act` through an elevation: the mechanism `sudo`, which enforces an
`authentication` that the whole grant requires, through its services of the stack, and tests no
other condition, so a grant of `machine_authority.act` whose condition names `presence`,
`origin_seat` or `origin_network` is an enforcement absence that names sudo, and the group of each
condition. The setting `groups` names them: `confirmation`, `wheel` by default, whose members run
every command as every account once they authenticate through the service `sudo`, with the
password or a factor that suffices in its place, `conjunction`, `sudo_conjunction` by default,
whose members authenticate through the service `sudo-conjunction`, which requires every factor
that applies to it beside the password, and `passage`, `sudo_passage` by default, whose members
run them without, and the machine has all three groups. The authorization makes every account
that has the grant `machine_authority.act` a member of one of them: of the group `conjunction`
where its condition names an `authentication` whose policy requires two factors or more, of the
group `confirmation` where it names another `authentication`, and of the group `passage` where it
names none. Since the authorization loses no contribution, a flavor with sudo states an
authorization. The adapter states no interface.

The sudoers always allow root and the members of the three groups to run every command as every
account, with the environment they choose, and name the service `sudo-conjunction` for the
members of the group `conjunction`. The adapter takes no rule of its own: who acts with the
authority of the machine is the grant `machine_authority.act` alone, so no line of the sudoers
reaches past the grants.

Below the rules, sudo shows its lecture as its setting `lecture` states: `first_elevation` by
default, as sudo does, `every_elevation`, or `omission`, which never shows it. It keeps
`TERMINFO_DIRS` and `TERMINFO` for root and the members of the three groups alone, so a terminal
whose description lives outside the system keeps working under sudo. The `confirmation` of the
port becomes `timestamp_timeout`, its `retention` in minutes, and `passwd_tries`, its `attempts`,
where the port states them.
The `search_directories` of the port become `secure_path`. Its own settings state the rest, each
none by default, which leaves the default of sudo: `prompt.timeout` becomes `passwd_timeout`, in
minutes, `timestamp.scope` becomes `timestamp_type`, `terminal`, `parent_process`, `account` or
`kernel`, and `logging.file` becomes `logfile`.

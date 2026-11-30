# Sudo

The adapter `sudo` of the port `flavors.(flavor).security.privilege_elevation`: `sudo` and
`sudoedit` as privileged programs at `/usr/bin/sudo` and `/usr/bin/sudoedit`, its PAM services
`sudo` and `sudo-conjunction`, and the real file `/etc/sudoers`, readable by root and its group
alone.

Its interface states the mechanism `sudo`, which enforces an `authentication` that the whole
grant requires, through its services of the stack, and tests no other condition, so a grant of
`machine_authority.act` whose condition names `presence`, `origin_seat` or `origin_network` is an
enforcement absence that names sudo. Its groups are `wheel`, whose members run every command as
every account once they authenticate through the service `sudo`, with the password or a factor
that suffices in its place, `sudo_conjunction`, whose members authenticate through the service
`sudo-conjunction`, which requires every factor that applies to it beside the password, and
`sudo_passage`, whose members run them without, and the machine has all three groups. The
authorization of the flavor makes every account that has the grant `machine_authority.act` a
member of one of them: of `sudo_conjunction` where its condition names an `authentication` whose
policy requires two factors or more, of `wheel` where it names another `authentication`, and of
`sudo_passage` where it names none.

The sudoers always allow root and the members of the three groups to run every command as every
account, with the environment they choose, and name the service `sudo-conjunction` for the
members of `sudo_conjunction`. The adapter declares no setting and takes no rule of its own: who
acts with the authority of the machine is the grant `machine_authority.act` alone, so no line of
the sudoers reaches past the grants.

Below the rules, sudo never shows its lecture, which it would show again after every start of a
machine whose root forgets it, and keeps `TERMINFO_DIRS` and `TERMINFO` for root and the members
of the three groups alone, so a terminal whose description lives outside the system keeps working
under sudo.

# Account database

The adapter `account_database` of the port `system.users`: the users of the system in the account
database of Linux, which the hierarchy of every flavor receives as account records, each through a
contribution addressed to its flavor. Root is always an account, with the identifier 0, the home
`/root` and its password locked, and every account the setting `accounts` states follows with the
home `/home/<name>` and the `identifier` it declares, or where it declares none, the one the
transition allocates and keeps. The login shell of an account in a flavor is the `login_path` of
the role `flavors.(flavor).session.shell` of that user in that flavor where the user has one, whose
package becomes a program of the hierarchy, else `/usr/bin/<program>` of the shell its login
states, whose package becomes a program of the hierarchy as well, else the `login.default_path` that
`base.userland` of that flavor states, such as `/bin/bash`. Every login shell is a path of the
Filesystem Hierarchy Standard, so `/etc/passwd` names no path of the store, and the adapter knows
no shell. Every record states the file of the password
of its account and no group of its own: an account joins a group only through the memberships that
the grants of the authorization realize. The transition realizes the records in `/etc/passwd`, `/etc/group`
and `/etc/shadow`, and gives every account of a person beside root its range of 65536 subordinate
identifiers of users and of groups in `/etc/subuid` and `/etc/subgid`, which its user namespaces
map, such as those of a rootless engine of containers; the range follows from the identifier the
transition keeps for the account, so it never changes.

Every account the setting `accounts` states has a home in every flavor, which the platform builds
from the preferences of the account. After every activation has realized the accounts, the step
`home_<name>` of the transition runs `cymenixos home activate` with the home of the account in the
current generation, the path `machine_home` names, with the rights of the account, its group and
its groups, and the environment of the account, `HOME`, `USER`, `LOGNAME`, `SHELL` and `PATH`,
through `setpriv`, so no variable of root reaches it. The home of the machine is the default of
the account: where the account has switched its home to a generation of its own, the step places
that generation again, and the home of the machine waits until the account rolls back to it.

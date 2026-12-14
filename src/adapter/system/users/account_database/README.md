# Account database

The adapter `account_database` of the port `system.users`: the users of the system in the account
database of Linux. It offers its realization in the channel `root` of the interface linux, the
account records of every flavor in the entry of that flavor. Root is always an account, with the identifier 0, the home
`/root` and its password locked, and every account the setting `accounts` states follows with the
home `/home/<name>` and the `identifier` it declares, or where it declares none, the one the
transition allocates and keeps. The login shell of an account in a flavor is `/usr/bin/<program>`
of the package of the role `flavors.(flavor).session.shell` of that user in that flavor where the
user has one, whose package becomes a program of the root, else `/usr/bin/<program>` of the shell its login
states, whose package becomes a program of the root as well, else the `login.default_path` that
the userland of that flavor offers in the channel `userland` of the interface `linux`, such as `/bin/bash`. Every login shell is a path of the
Filesystem Hierarchy Standard, so `/etc/passwd` names no path of the store, and the adapter knows
no shell. Its setting `accounts` states the `password` of every account that has one, by the
name the port states for it, the secret that contains the hash of its password, such as `password = ./password.age` beside the
setting, which the adapter offers as the secret `accounts/<name>/password` in the channel `secrets`
of the interface `linux` and reads from where the adapter of the secrets of each flavor places it;
it depends on the adapters of the secrets of every flavor, `flavors.(flavor).security.secrets`, as a
`required_map`, so a machine without one is an error at the adapter; an account without one has its
password locked, and a name the port does not
state is an error at `adapters.account_database.accounts.<name>`. Every record states the file of
the password of its account and no group of its own: an account joins a group only through the memberships that
the grants of the authorization realize. The transition realizes the records in `/etc/passwd`, `/etc/group`
and `/etc/shadow`, and gives every account of the machine beside root its range of 65536 subordinate
identifiers of users and of groups in `/etc/subuid` and `/etc/subgid`, which its user namespaces
map, such as those of a rootless engine of containers; the range follows from the identifier the
transition keeps for the account, so it never changes.

Every account the setting `accounts` states has a home in every flavor, which the platform builds
from the preferences of the account. After every other phase of an activation, so the accounts are
realized and every secret of an account is placed and its own, an invocation of the phase
`home_activation` for every account runs `cymenixos home activate` with the home of the account in the
current generation, the path `machine_home` names, with the rights of the account, its group and
its groups, and the environment of the account, `HOME`, `USER`, `LOGNAME`, `SHELL` and `PATH`,
through `setpriv`, so no variable of root reaches it. The home of the machine is the default of
the account: where the account has switched its home to a generation of its own, the invocation
places
that generation again, and the home of the machine waits until the account rolls back to it.

For every flavor, it offers the probe `login_shells` in the channel `probes`, which expects every account with a shell to have that login shell in `/etc/passwd`.

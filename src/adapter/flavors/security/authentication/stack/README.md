# Stack

The port `flavors.(flavor).security.authentication.stack`, an `Option`: the stack that
authenticates an account for every service of a flavor, such as `login`. Its adapter reads the
services, the factors and the participants other adapters offer in the channel `authentication` of
the interface `linux`, whose structure `cymenixos.linux.structures.channels.authentication` is
`authentication.work` of the structures of the platform Linux, which extends the one of
`src/core/security`: each service by the name its program requests the stack by and its purpose,
and each factor and each participant by the purposes of the services it joins and the modules its
provider renders, one for every interface of modules its tool offers. The port states no interface
of modules: its adapter knows the interface through which it loads modules, such as `pam`, takes
the module of that interface from every factor and every participant and refuses one that offers
none, so the stack knows no tool of another adapter and no provider knows which
adapter the stack has.

Every adapter that offers in the channel `authentication`, such as the login, a display manager,
the remote shell, the elevation of privileges, the authorization, a lock or a method of
authentication, requires it: a value it offers in a flavor without a stack is an error at
`<node>.realization.authentication` of that adapter. Each authenticates through the stack and
cannot work without it, so a flavor that selects one also selects a stack. A keyring, which
unlocks without the stack as well, requires the channel the same way. A provider cannot read the
interface of the stack as a dependency of its own, since a provider that depends on the adapter
that reads its offer is a cycle.

It reads no home of a user. The variables of the sessions of a user come from the current
generation of the home of that user, which the user switches without privilege, so the stack,
which runs as root, never reads them: the login shell of the user reads them with the rights of
the user, as the file hierarchy of the platform states it.

Its settings state how every adapter checks a password. `password.hash.algorithm` names the hash
of a new password, `yescrypt` unless it names `gost_yescrypt`, `blowfish`, `sha512` or `sha256`.
It is no empty default, since a check of the password without a hash it names falls back to the
traditional crypt, which retains only the first eight characters. `password.emptiness`, `false`
by default or `true`, states whether an account whose password is empty may set a new one,
and `password.quality`, none by default, states the `length.minimum` and the `classes.minimum` of
the characters of a new password, each none by default, which leaves the default of the check.
`lockout`, none by default, locks an account out after the number of `attempts` of a wrong
password within its `interval`, for its `duration`, each a duration in whole seconds, and
`failure.delay`, none by default, replaces the delay that follows a wrong password, two seconds
unless it names another. `ordinary_account.identifier.minimum`, 1000 by default, is the lowest
identifier of an account that a passage of every account admits.

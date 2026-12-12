# Stack

The port `flavors.(flavor).security.authentication.stack`, required wherever the authentication
of a flavor is stated: the stack that authenticates a person for every service of a flavor, such
as `login`. It receives the services, the factors and the participants other ports need, as
`authentication.work` of the structures of the platform Linux states them, which extends the one of
`src/core/security`: each factor and each participant by its kind, the settings of its kind and
the module of PAM of the tool of its contributor, so the stack knows no tool of another adapter.

It reads no home of a user. The variables of the sessions of a user come from the current
generation of the home of that user, which the user switches without privilege, so the stack,
which runs as root, never reads them: the login shell of the user reads them with the rights of
the user, as the file hierarchy of the platform states it.

Its settings state how every adapter checks a password. `password.hash.algorithm` names the hash
of a new password, `yescrypt` unless it names `gost_yescrypt`, `blowfish`, `sha512` or `sha256`.
It is no empty default, since a check of the password without a hash it names falls back to the
traditional crypt, which keeps only the first eight characters. `password.emptiness`, `refusal`
by default or `acceptance`, states whether an account whose password is empty may set a new one,
and `password.quality`, none by default, states the `length.minimum` and the `classes.minimum` of
the characters of a new password, each none by default, which leaves the default of the check.
`lockout`, none by default, locks an account out after the number of `attempts` of a wrong
password within its `interval`, for its `duration`, each a duration in whole seconds, and
`failure.delay`, none by default, replaces the delay that follows a wrong password, two seconds
unless it names another. `ordinary_account.identifier.minimum`, 1000 by default, is the lowest
identifier of an account that a passage of every account admits.

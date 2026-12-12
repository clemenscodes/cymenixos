# U2F

The adapter `u2f` of the port `flavors.(flavor).security.authentication.methods.(method)`:
a hardware key, such as a YubiKey, that proves the identity of an account by touch. It hands the
stack of authentication a factor of the kind `u2f` for every service the `services` of the port
name, or for every service, if they name none, whose settings name the file of the keys,
`/etc/u2f_keys`, so a touch of a registered key ends the authentication and any other attempt
falls through to the password. The factor names `pam_u2f` of its package as its module, which
checks the key.

Each of its `registrations` is an account and the mappings of its keys, as `pamu2fcfg`
prints them. They become the real file `/etc/u2f_keys`, one line per account, which the factor
names. `pam_u2f` is a program of the generation, so `pamu2fcfg` is at hand to register a key.

A service that runs as the account, such as a lock screen, reaches the key only where the
account at the seat has access to it. The device rules `70-u2f.rules` of libfido2 tag every
known FIDO key for that access, which the login of the machine grants, and give it the group
`plugdev`, which the machine has for them.

The `position` of the port orders it among the other factors.

Its settings beside the registrations are those of the kind `u2f`, which it hands the stack: its
`cue`, `omission` by default, as for `pam_u2f` itself, or `display`, which shows a request to
touch the key, its `verification`, whose `pin` and `user` are each a `requirement`, an `omission`
or none, which leaves the choice to the key, its `origin`, none by default, which leaves
`pam://` and the name of the host, and its `unregistered_account`, `refusal` by default or
`passage`, which lets an account without a registered key pass this factor.

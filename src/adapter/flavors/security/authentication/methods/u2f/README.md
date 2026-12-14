# U2F

The adapter `u2f` of the port `flavors.(flavor).security.authentication.methods.(method)`:
a hardware key, such as a YubiKey, that proves the identity of an account by touch. It offers a
factor in the channel `authentication` of the interface `linux` for every service whose purpose the `purposes` of the port name,
or for every service, if they name none, so a touch of a registered key ends the authentication
and any other attempt falls through to the password. The factor offers one module, for the
interface `pam`: `pam_u2f` of its package, with the arguments the adapter renders from its own
settings, `authfile=/etc/u2f_keys`, `cue` where its `cue` is `true`, `pinverification` and
`userverification` as its `verification` states them, its `origin` where it names one and
`nouserok` where its `unregistered_account.passage` is `true`. A stack of another interface refuses
the factor.

Each of its `registrations` is an account and the mappings of its keys, as `pamu2fcfg`
prints them. They become the real file `/etc/u2f_keys`, one line per account, which the module
reads. `pam_u2f` is a program of the generation, so `pamu2fcfg` is at hand to register a key. The
adapter offers that program and that file in the channel `root` of the interface `linux`.

A service that runs as the account, such as a lock screen, reaches the key only where the
account at the seat has access to it. That access belongs to the hardware tokens of the flavor,
`flavors.(flavor).security.tokens.hardware_token`, whose adapters state the device rules of their
keys, so the method knows no device and no group of a key.

Its settings beside the registrations state how the key proves the identity: its `cue`,
`false` by default, as for `pam_u2f` itself, or `true`, which shows a request to touch the
key, its `verification`, whose `pin` and `user` are each `true`, `false` or none,
which leaves the choice to the key, its `origin`, none by default, which leaves `pam://` and the
name of the host, and its `unregistered_account.passage`, `false` by default or `true`, which lets an
account without a registered key pass this factor.

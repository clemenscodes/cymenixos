# Keyring

The port `flavors.(flavor).security.keyring`, an `Option`: the store of the credentials of an
account that opens with its login. Its setting `purposes` names the purposes of the services of the
stack whose login opens it, `console_login` unless it states others.

It depends on no port. It cannot follow the key agent of a user,
`flavors.(flavor).applications.keys.agent`: an editor reads the keyring, and the key agent
depends through the desktop of its user on that editor, so the dependency would be a cycle. An
adapter that offers an agent of its own states in a setting of its own whether it starts it.

Its interface states nothing. The protocol through which a program reaches the keyring belongs to
the interface of its system: an adapter for Linux offers it in the channel `keyring` of the
interface `linux`, such as `secret_service`, the Secret Service of freedesktop.org on the session
bus, which libsecret speaks, so a program stores its secrets there without knowing the adapter.

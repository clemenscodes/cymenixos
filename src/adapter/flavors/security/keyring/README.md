# Keyring

The port `flavors.(flavor).security.keyring`, an `Option`: the store of the credentials of an
account that opens with its login. Its setting `services` names the services of the stack whose
login opens it, `login` unless it states others.

It depends on no port. It cannot follow the key agent of a user,
`flavors.(flavor).applications.keys.agent`: an editor reads the keyring, and the key agent
depends through the desktop of its user on that editor, so the dependency would be a cycle. An
adapter that offers an agent of its own states in a setting of its own whether it starts it.

Its interface states the `protocol` through which a program reaches the keyring, so a program
stores its secrets there without knowing the adapter: `secret_service`, the Secret Service of
freedesktop.org on the session bus, which libsecret speaks.

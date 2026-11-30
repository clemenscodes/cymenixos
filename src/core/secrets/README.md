# Secrets

The structures of the secrets. `secret` is a secret that the port
`flavors.(flavor).security.secrets` decrypts while a flavor activates: its name and its owner, an
account, or none where it belongs to the machine. Who may read its file on a platform is a
structure of that platform that extends this one.

`identities` names the file of the identity that decrypts the secrets: `decryption`, the file of
the key that serves the decryption alone. A platform extends it with the identities it offers
beside it.

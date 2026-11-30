# Secrets

The secrets on Linux, extending `src/core/secrets`. `secret` adds the mode of the file of a secret,
`0400` unless it states another, so only its owner reads it. `identities` adds `remote_shell`, the
file of the key of the identity of the remote shell, none by default, which decrypts the secrets
as well, so a machine or a person whose identity of the remote shell exists needs no second key.
Every adapter of the secrets of the machine or of a person takes its identities in this structure.

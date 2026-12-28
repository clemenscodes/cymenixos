# Secrets

The port `flavors.(flavor).security.secrets`, a `List`: the adapters that decrypt the secrets of a
flavor while it activates, side by side. No adapter of the secrets states a secret: the setting
that needs one states its source beside itself, such as `password = ./password.age`, and the
adapter of that setting offers it, an `offer` of `src/core/secrets` with its name, its source, its
owner, an account, or none where it belongs to the machine, and its mode, in the channel `secrets`
of the interface `linux` or in the field `secrets` of the channel `home` of an account, as the
owner decided on 2026-12-14. Every adapter recognizes the sources it decrypts by their content
alone, through its `claim`, takes every offered secret it claims and decrypts it into a file that
only its owner reads; no other code of CymenixOS knows a format of a secret.

Its interface is the `publication` of `src/core/secrets`: the `directory` of the secrets of the
machine, the `account_directory` below which the secrets of every account are written in a directory of
the account's name, private to that account, and the `claim`, its recognition of a source. Every consumer of a secret depends
on this port as a `required_map` and reads, through `cymenixos.secrets.reading`, where the adapter
that claims its secret writes it; a secret no selected adapter claims, or two claim, is an error at
the setting that states it. Every adapter publishes its secrets below `/run/secrets` through
the family `publication`, so the adapters share that directory, and two adapters that name one
secret are an error of the start. How an adapter reaches what decrypts its secrets is a matter of
that adapter, and an adapter that has no secret to write does nothing and needs no decryption.

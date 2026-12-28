# Secrets

The secrets of a machine and of its accounts: a value the machine receives while it starts, never
in plain text at its build. `secret` is the type of a setting that needs one, named after what it
is, such as `password`, `token` or `private_key`. Its value is the source of the secret, a path
beside the setting, such as `password = ./password.age`, or a text, and a path lands in the store
as the configuration is filled. What the source is, and how a secret is retained in it, is the
knowledge of the adapters of the secrets alone, as the owner decided on 2026-12-14: no consumer
names a format or a tool.

`offer` is a secret that a consumer offers to the adapters of the secrets in the channel `secrets`
of the machine, or in the field `secrets` of the channel `home` of an account: its `name`, the
path below the location of the secrets of the machine or of its owner; its `source`; its `owner`, an
account, or none where it belongs to the machine; and its
`provision_path`, none by default, or the persistent path it lands at instead, once while the
machine starts, such as a host key.

`publication` is the interface of every adapter of the secrets: the `directory` where it writes the
secrets of the machine, the `account_directory` below which the secrets of every account are written in a
directory of the account's name, and its `claim`, the function with which the adapter says, by its own knowledge of its
format, whether it decrypts a source, so the core never reads a source, and its `decryption`, the
program that prints a secret from its source and its name, racing every card of the owner here and
forwarded, which a deployment runs where it needs a secret before the machine starts. `reading`
is what a consumer does with a secret it states: it takes the `publications` of the adapters of the
secrets it depends on, the `path` of its setting, the `name`, the `source` and the `owner`, none
by default, and yields the `offer`, the `path` where the claiming adapter writes the secret, and
its `errors`: a secret that no adapter claims, or that two claim, is an error at its setting.

A consumer of a secret depends on the port of the secrets with `type.required_map`, so the absence
of every adapter of the secrets is an error of the consumer, whether or not it states a secret.
No key of a machine or of an account decrypts a secret: the cards of the owner alone do, as the
owner decided on 2026-12-13, so the core states no identity.

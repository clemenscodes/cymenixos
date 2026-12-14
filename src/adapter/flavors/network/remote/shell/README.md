# Shell

The port `flavors.(flavor).network.remote.shell`, an `Option`: the login over the network. Its
settings state the `ports` it listens on, 22 unless it states others, the `host_key` of the
flavor, its `file` and its `comment`, none unless it states one, the
`authorized_keys` of every account by its name, and its `login`, whose `password` is `false` by
default, so an account logs in with its key alone, or `true`, so it may log in with its
password as well. The port states no secret, so an adapter that reads none, such as `dropbear`, depends
on no adapter of the secrets; `openssh` provisions the host key from a secret of its own settings.
Its interface yields its `authorized_keys`, so the endpoint of the unlocking admits the keys the machine states
here once, never a copy of them.

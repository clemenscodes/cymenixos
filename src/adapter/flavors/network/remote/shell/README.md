# Shell

The port `flavors.(flavor).network.remote.shell`, an `Option`: the login over the network. Its
settings state the `ports` it listens on, 22 unless it states others, the `host_key` of the
flavor, its `file` and its `comment`, none unless it states one, the
`authorized_keys` of every account by its name, and its `login`, whose `password` is `refusal` by
default, so an account logs in with its key alone, or `acceptance`, so it may log in with its
password as well.

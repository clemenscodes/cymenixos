# Secrets

The port `flavors.(flavor).security.secrets`, an `Option`: the secrets a flavor decrypts while it
activates. Its setting `files` states every secret by its name, its owner, an account, or none
where it belongs to the machine, and the mode of its file, `0400` unless it states another, and its
adapter decrypts each of them into a file that only its owner reads.

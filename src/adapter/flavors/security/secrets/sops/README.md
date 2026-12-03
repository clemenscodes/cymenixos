# Sops

The adapter `sops` of the port `flavors.(flavor).security.secrets`: it decrypts the `files`
of the port from one file of `sops`, the `encrypted_file` of its settings, with the key of
`age` in the file `identities.decryption` and, where `identities.remote_shell` names a key of SSH
as well, with that key turned into a key of `age` by `ssh-to-age`, as a second identity. The
identities are the structure `identities` of `core.secrets`. A key of SSH
that is absent leaves the key of `age` alone and a message in the log. Each secret is a step
of every activation that runs `decrypt_secret`, the script `decryption.sh`, which runs `sops`
and leaves a real file below `/run/secrets`, named like the secret. A name with slashes, such
as `rclone/gdrive/token`, reads the nested key of the file and becomes nested directories. The
secret is decrypted beside its path, readable by root alone, receives its owner and its mode
there, and is then renamed over its path, so no secret is ever readable by anyone else and a
secret of the previous activation is replaced whole.

A secret without an owner belongs to the machine, so root owns it, named by its identifier `0:0`,
since the accounts of a root that every start renews do not exist yet, and it is a preparation step, so
it exists before the activation realizes the accounts, as the hash of a password must; every other
secret waits for the activation, which writes the account that owns it. Every step waits for each
step `prerequisites` lists as a prerequisite, such as the mount of the file system with the key.

`sops`, `age` and `ssh-to-age` are programs of the generation, for the administrator of the machine,
and so is `sops-key-setup`, the script `key_setup.sh`, which writes the key of `age` of the
account that runs it, turned from its key of SSH `~/.ssh/id_ed25519` into
`~/.config/sops/age/keys.txt`, readable by that account alone, and prints the recipient of that
key.

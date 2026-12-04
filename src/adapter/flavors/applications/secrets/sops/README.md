# Sops

The adapter `sops` of the port `flavors.(flavor).applications.secrets`: the secrets of a person,
decrypted from one file of `sops`, the `encrypted_file` of its settings, at every activation of
the home, with the rights of the user alone. Every secret the node names is a step after the
placement of the home, which leaves a real file that the user alone reads in the `directory` of
its settings, `.config/sops-nix/secrets` below the home by default, named like the secret. A name
with slashes, such as `email/me@example.com/password`, reads the nested key of the file and becomes
nested directories. The secret is decrypted beside its path and renamed over it, so a secret of
the previous activation is replaced whole, and no secret ever enters the store.

The key of `age` is the file `identities.decryption` below the home, or at its own path where
the path is absolute, such as a key the machine keeps outside the home, and where
`identities.remote_shell` names a key of SSH the same way, `sops` tries that key too. The
identities are the structure `identities` of `core.secrets`. A step before every secret generates
the key of `age` where the file is absent, as sops-nix does, so a missing key never stops the
decryption with the key of SSH. `.config/sops` and `.config/sops-nix` are directories the machine
keeps across starts. Its interface offers the directory of the secrets, relative to the home.

The step `secret_directory` before every secret makes the `directory` a directory: whatever else
is at its path, such as the link into the directory of the runtime that sops-nix of NixOS leaves
there and that is gone after a start, is replaced, since only what the machine declares lasts
across a switch.

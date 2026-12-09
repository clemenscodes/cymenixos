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

Every entry of `provisions` is a key of the machine that the machine cannot decrypt before it has
it, such as the key of age of `identities.decryption` itself or a host key of SSH. Its
`encrypted_file` is a file of age in the repository of the machine, encrypted for the keys of age in
the slots of PIV of the cards of its owner, so every card yields the same key. Each is a step of the
provisioning of the plan `boot`, before every other step of that plan, `provision_secret`, the script `provisioning.sh`, which `cymenixos install` follows
inside the root it installs, in the terminal of the person who installs, and which every later boot
and switch follows as well: where its `path` exists, it does nothing; otherwise it reads every slot
of every inserted card with a key of age from `age-plugin-yubikey --list-all`, also one the plugin
did not generate itself, asks `age-plugin-yubikey --identity` with the serial and the slot of each
for its identity, lets `rage` decrypt the file with those identities, which asks for the PIV PIN
through `card-pinentry` of the platform in `PINENTRY_PROGRAM`, so the pinentry of every agent of
GnuPG the person reaches asks for it on the screen of its machine, and for a touch of the card, and
before that it names on standard error that the PIV
of a card is asked, not its FIDO2, and every serial and slot it offers with the name and the policies
of PIN and touch the plugin lists, and places the file at its `path` with the owner `0:0` and its
`mode`, by default `0400`, the same way a secret is placed. `rage` decrypts and not `sops`, since
`sops` passes no request of a plugin for a PIN on to a pinentry. The install creates no account,
so where a provision names another `owner`, a step of every activation, `ownership`, after the
activation has realized the accounts, gives the file to that owner. So a machine is provisioned
anew with a card inserted and no key copied by hand. The card may stay at the client of a
deployment: `cymenixos deploy` forwards the socket of pcscd of the person to the system in memory
and names it in `PCSCLITE_CSOCK_NAME`, which `age-plugin-yubikey` reads, so the person types the PIN
and touches the card at the client. `provisioning_identity` names a file of
identities of age that replaces the card, for a machine without one, such as a gate.

`sops`, `age` and `ssh-to-age` are programs of the generation, for the administrator of the machine,
and so is `sops-key-setup`, the script `key_setup.sh`, which writes the key of `age` of the
account that runs it, turned from its key of SSH `~/.ssh/id_ed25519` into
`~/.config/sops/age/keys.txt`, readable by that account alone, and prints the recipient of that
key.

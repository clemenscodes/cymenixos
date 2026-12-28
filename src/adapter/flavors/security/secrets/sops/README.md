# Sops

The adapter `sops` of the port `flavors.(flavor).security.secrets`: it decrypts every secret whose
source is a document of `sops`, which its `claim` recognizes by the metadata `sops` of the document,
in YAML or in JSON, offered in the channel `secrets` of the interface `linux` or in the field
`secrets` of the channel `home`, its key in the document being the path where it is written below the
location of the secrets, such as `home/alice/gh/token`, from the documents the settings state, sealed
for the hardware tokens of the owner or a file of identities. No key of the machine or of an
account decrypts a secret, as the owner decided on 2026-12-13: the decryption unseals the key
of every file, the 32 bytes that `sops` seals for every recipient in `sops.age`, once at every
start and every switch, and `cymenixos extract` opens every secret with that key, as the README
of the adapter `sops` of the port `SecretExtraction` of `crates/transition` states. The file
is in the store as JSON, which `yq` turns from the file of `sops` in `sealing_document` beside it, so its keys retain their order.

One invocation of the phase `preparation`, after the system mounts and before the activation,
runs `secret_opening`, the script `publication.sh`, with the sealing of every file and every secret as its arguments. The sealing of a file is `secrets_` and the first 16
hexadecimal digits of the SHA-256 of its path. The invocation first takes the key of every file into
`/run/cymenixos/secrets/<sealing>.key`, readable by root alone, from the first of these that has
it:

- the keyring of root in the kernel, where the unlock of this start from afar written it under
  the `keyring_prefix` an unlocking offers in the channel `sealed_keys` of the interface `linux` and
  `<sealing>`, which it removes from there; where no adapter offers a prefix, this source is absent;
- the decryption its settings state in `decryption`, through the family `decryption`, for every
  file still without its key, in one call: the file of identities of age
  `decryption.identity_file`, where it names one, for a machine without tokens, such as a gate,
  and, where `decryption.hardware_tokens` is true, the `decryption_program` of every adapter the
  flavor selects in `security.tokens.hardware_token`. At a start, where the invocation is a child
  of the init, the decryption asks again every three seconds until a token answers, so a start waits for
  the token as it waits for the passphrase; under a switch a decryption that opens nothing ends
  the switch with an error.

The invocation then opens every secret with `cymenixos extract`, as the README of the adapter `sops` of
the port `SecretExtraction` of `crates/transition` states, into a directory of its own below
`/run/cymenixos/secret_generations`, in memory, root owning every secret with its mode, `0400`
unless it states another, and every directory of an account `0700`. It then turns `/run/secrets`
into a link to that directory with one rename and removes every earlier directory, so a secret
that no declaration names any longer, such as one of a removed account, leaves at the next switch,
and no secret is ever on a disk, half written, or readable by anyone else. Whatever ends the invocation,
a failure among them, it removes every key. A name with slashes, such as
`rclone/gdrive/token`, reads the nested key of the file and becomes nested directories. A name
with an empty segment, a segment `.` or `..`, or a character that is not printable, and
two secrets at one path, are errors of the evaluation. A secret of an account is at
`/run/secrets/home/<user>/<name>`.

The accounts do not exist before the activation, so every account that owns a secret, of the node
or of an account, has an invocation of the phase `transition`, after the activation and the publication of the
secrets, which gives that account its secrets and its directory. The adapter offers its program
and its invocations in the channel `root` of the interface `linux`.

At a start the adapter opens its documents through the decryption of the machine, the tokens of
the owner. It does not yet open them with the one touch of the unlocking, as the adapter `age`
does, so a machine whose start must ask nothing beyond the unlocking selects `age`.

Every secret that states a `provision_path` is a key of the machine that the machine needs before
it runs, such as a host key of SSH. Each is an invocation of the phase `provisioning`, before every
invocation of the phase `boot`, `provision_secret`, the script `provisioning.sh`, which
`cymenixos install` follows inside the root it installs, in the terminal of the owner who
installs, and which every later boot and switch follows as well: where its `provision_path`
exists, it does nothing; otherwise it names on standard error the file it decrypts, decrypts it
through the same decryption, and writes the file at its `provision_path` with the owner `0:0` and
its `mode`, by default `0400`. The install creates no account, so where it names an `owner`, an
invocation of the phase `transition`, after the activation has realized the accounts, gives the
file to that owner.

Where its setting `replacement`, none by default, states a check, every secret reads its `document`
instead of its source,
and the `identity_file` of the replacement decrypts it, so a check of a machine replaces every
secret of the machine with one of its own. Its `claim` then recognizes that `document` by its path
and claims no other file beside it, and it reads neither, since the test values are built and an
evaluation builds nothing. An adapter that has no secret to write offers no work and needs no
decryption.

`sops` is a program of the generation, for the owner who edits a file of secrets.

The adapter knows no token. It depends on the interface of every adapter of
`security.tokens.hardware_token`, as `tokens.hardware_token`, and reads only the program of
decryption each states, where its configuration chooses the tokens. A decryption with neither a
file of identities nor hardware tokens, and hardware tokens where no token of the flavor states a
program of decryption, are errors of the evaluation.

Its `decryption`, the program `card_decryption <source> <name>`, unseals the key of the document
with `cymenixos card decryption`, which races every card of the owner here and forwarded, and
prints the value `<name>` with `cymenixos extract`, so `deploy` and `enroll` read a secret such as
the passphrase of an unlocking through it; neither the key nor the document as JSON reaches a file.

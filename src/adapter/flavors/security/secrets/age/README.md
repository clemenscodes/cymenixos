# Age

The adapter `age` of the port `flavors.(flavor).security.secrets`: every secret is a file of
age of its own, encrypted for the hardware tokens of the owner, or for a file of identities. Its
`claim` recognizes a file of age by its header `age-encryption.org/v1` or by its armor
`-----BEGIN AGE ENCRYPTED FILE-----`, so it takes every secret whose source is such a file, offered
in the channel `secrets` of the interface `linux` or in the field `secrets` of the channel `home`.
No key of the machine or of an account decrypts a secret, as the owner decided on 2026-12-13, and
no format beside age is
involved: `cymenixos split` turns a file of sops into such a directory once.

One invocation of the phase `preparation`, after the system mounts and before the activation,
runs `secret_opening`, the script `publication.sh`, with every secret as its arguments: its sealing, `secret_` and the first 16 hexadecimal digits of the SHA-256 of the path
of its file, the file, its location below `/run/secrets` and its mode. The invocation writes every secret
into a directory of its own below `/run/cymenixos/secret_generations`, in memory, from the first of
these that has it:

- the keyring of root in the kernel, where the unlock of this start from afar written the secret
  itself under the `keyring_prefix` an unlocking offers in the channel `sealed_keys` of the interface `linux` and
  `<sealing>`, which it removes from there; where no adapter offers a prefix, this source is absent;
- the decryption its settings state in `decryption`, through the family `decryption`, for every
  secret still missing, in one call: the file of identities of age `decryption.identity_file`,
  where it names one, for a machine without tokens, such as a gate, and, where
  `decryption.hardware_tokens` is true, the `decryption_program` of every adapter the flavor
  selects in `security.tokens.hardware_token`. At a start, where the invocation is a child of the init,
  the decryption asks again every three seconds until a token answers, so a start waits for the
  token as it waits for the passphrase; under a switch a decryption that opens nothing ends the
  switch with an error.

Every secret retains its mode, `0400` unless it states another, and every directory of an account
`0700`. The invocation then turns `/run/secrets` into a link to that directory with one rename and removes
every earlier directory, so a secret no declaration names any longer leaves at the next switch, and
no secret is ever on a disk, half written, or readable by anyone else. A name with an empty segment,
a segment `.` or `..`, or a character that is not printable, two secrets at one path, a secret below
another, a decryption with neither a file of identities nor hardware tokens, and hardware tokens
where no token of the flavor states a program of decryption, are errors of the evaluation. Every
account that owns a secret has an invocation of the phase `transition`, after the activation and
the publication of the secrets, which gives that account its secrets and its directory. The adapter offers
its program and its invocations in the channel `root` of the interface `linux`.

At a start the publication opens every secret with the sealing key that the one touch of the
unlocking leaves in the keyring under `cymenixos:sealed:<fingerprint>` of the card: it turns that
key into an identity of age through `cymenixos card identity`, so a start asks the card no further
time and no PIN. A secret that no sealing key opens, such as one sealed for no card of the
unlocking yet, falls back to the decryption of the machine through the tokens.

Every secret that states a `provision_path` is a key of the machine that the machine needs before
it runs, such as a host key of SSH: an invocation of the phase `provisioning`, `provision_secret`,
writes it at its `provision_path` where nothing is there yet, through the same decryption, and the
adapter writes it nowhere else and seals it for no unlock; where it names an `owner`, an
invocation of the phase `transition` gives the file to that owner.

Where its setting `replacement`, none by default, states a check, every secret reads its file from
`<directory>/<path>.age` of the replacement instead of its source, the path being where it is
written below the location of the secrets, such as `home/alice/gh/token`, and the `identity_file` of the
replacement decrypts it, so a check of a machine replaces every secret of the machine with one of
its own. The publication then tries no key of the unlocking: the emulated card of a check makes its
credential during the installation, so no test value can name it, and age would refuse every one
with an error. On a machine such a refusal stays on the console. Its `claim` then recognizes a file
below that directory by its path and never reads it, since the test values are built and an
evaluation builds nothing. An adapter that has no secret to write offers no work and needs no
decryption. The `decryption` of its interface, which reads a secret of a setting such as the
passphrase of the unlocking, then runs `cymenixos card decryption --identity` with that identity in
location of the race of the cards.

`age` is a program of the generation, for the owner who encrypts a secret.

The adapter knows no token. It depends on the interface of every adapter of
`security.tokens.hardware_token`, as `tokens.hardware_token`, and reads only the program of
decryption each states, where its configuration chooses the tokens; everything a token needs to
decrypt is the knowledge of the adapter of that token.

Its `decryption`, the program `card_decryption <source> <name>`, runs `cymenixos card decryption`
on the source, which races every card of the owner here and forwarded and prints the secret, so
`deploy` and `enroll` read a secret such as the passphrase of an unlocking through it.

Where it writes or provides a secret, it offers the probe `secret_publication` in the channel `probes`, which expects `/run/secrets` to be a directory, every written secret to be a link into the current generation of `age`, no key of the secrets to stay in memory, and no home to retain a key of age below `.config/sops/age`.

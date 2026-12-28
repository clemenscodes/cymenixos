# Secret publication probe

The family `publication_probe` beside the adapters of the secrets, `age` and `sops`, which read it
from `cymenixos.tree.families."flavors/security/secrets/publication_probe"`. Its `probe` takes the
`owner`, the name of the adapter whose generations below `/run/cymenixos/secret_generations` contain
its secrets, the `published_paths` of its secrets below `/run/secrets` and the `private_directories`
of its accounts, such as `home/alice`, and yields the probe `secret_publication_<owner>` of the
channel `probes`: `/run/secrets` is a directory, every written secret is a link into the current
generation of the adapter, every private directory belongs to its account with the mode 0700, no
key of the secrets stays in memory after the start, and no home retains a key of age below
`.config/sops/age`.

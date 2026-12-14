# Secret placement probe

The family `placement_probe` beside the adapters of the secrets, `age` and `sops`, which read it
from `cymenixos.tree.families."flavors/security/secrets/placement_probe"`. Its `probe` takes the
`owner`, the name of the adapter whose generations below `/run/cymenixos/secret_generations` contain
its secrets, the `placed_paths` of its secrets below `/run/secrets` and the `private_directories`
of its accounts, such as `home/alice`, and yields the probe `secret_placement_<owner>` of the
channel `probes`: `/run/secrets` is a directory, every placed secret is a link into the current
generation of the adapter, every private directory belongs to its account with the mode 0700, no
key of the secrets stays in memory after the start, and no home keeps a key of age below
`.config/sops/age`.

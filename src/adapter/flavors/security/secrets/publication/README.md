# Secret publication

The family `publication` beside the adapters of the secrets, `age` and `sops`, which read it
from `cymenixos.tree.families."flavors/security/secrets/publication"`. Its `program` is
the program `secret_publication --owner <adapter> --generation
<directory> [--secret <path>]... [--private <directory>]...`, which publishes the secrets an adapter of
`flavors.(flavor).security.secrets` written into a generation of its own, so several adapters of the
secrets publish below `/run/secrets` side by side. Every adapter retains its generations below
`/run/cymenixos/secret_generations/<adapter>`, and the link `current` there names its latest one,
which the program turns with one rename, so every secret of an adapter changes at once. Every
secret `<path>` is a link `/run/secrets/<path>` to `current/<path>` of its adapter, and every
private directory, such as `home/<account>`, is a directory of the mode `0700` below `/run/secrets`, whose parents are `0755`,
which the adapter gives its account; the same directory in the generation is `0711`, so the account
reaches its own secrets through the link, each of the mode its adapter set.

The program removes every link the same adapter published at its earlier run and no longer names,
and never a link of another adapter: a path that another adapter published is an error that names
it, since two adapters never name one secret. Every earlier generation of the adapter leaves, and so
does a generation of the time when `/run/secrets` was one link to one generation. The adapter retains
the lock of the generations while the program runs, so two adapters never publish at once.

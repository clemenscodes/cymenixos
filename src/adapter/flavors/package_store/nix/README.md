# Nix

The adapter `nix` of the port `flavors.(flavor).package_store`, with the Nix of its `package`,
that of nixpkgs by default. It runs the daemon of Nix as a service, `nix_daemon`, and writes
`/etc/nix/nix.conf` and `/etc/nix/registry.json` as one directory. The `caches`,
`public_keys`, `signatures` and `build` of the port become the lines `substituters`,
`trusted-public-keys`, `require-sigs`, `cores`, `max-jobs`, `sandbox` and `builders`. Where the
port states no `caches`, the adapter takes those of its `substitution.public_cache`, the
public cache of Nix, `https://cache.nixos.org/`, by default, and where it states no `public_keys`,
those of the same setting, the key of that cache by default. The daemon
admits `root` and the groups `package_store` and `package_store_administration` as its
`allowed-users`, and trusts `root` and the group `package_store_administration` alone. The adapter
offers both groups in the channel `authorization` of the interface `linux` as the realizations of
`package_store.use` and `package_store.administer`, so an account reaches the daemon only through a grant, and its trust
only through a grant that the operator acknowledges. Where the port states a `collection`, the adapter
offers in the channel `tasks` the task `package_store_collection`, which runs `nix-collect-garbage`, with
`--delete-older-than` and the age in days where the collection states one. Since
`nix-collect-garbage` counts whole days, an age that is no whole number of days is an error at
`collection.age`.

Its settings name its `experimental_features`, `nix-command` and `flakes` by default, its
`retention`, whose `outputs`, `false` by default or `true` with every derivation the store retains,
and whose `derivations`, `false` by default, so a collection of the garbage removes every
derivation no root names itself, such as the derivation of a package a machine no longer builds,
or `true` with every output the store retains, its `optimisation.automation`, `false` by default or
`true`, which joins identical files of the store, and its `build`: the `account_count` of its build accounts, `nixbld1` to `nixbld32` by
default, which belong to the group `nixbld`, its `continuation`, `false` by default or `true`,
which goes on with the other builds once a build fails, its `substitution`, `machine` by
default or `remote_builder`, which lets a remote builder fetch from its own substituters, and its
`sandbox`, whose `fallback` is `true` by default, as Nix has it, so a build runs without
the sandbox where the kernel cannot set one up, or `false`.

Its `substitution` states its `public_cache`, its
`fallback`, `false` by default or `true`, which builds a path from source once no
substituter supplies it, and its `timeout`, a `duration` in whole seconds for every connection to a
substituter, the default of Nix where it states none. Its `free_space` states a `minimum` and a
`maximum`, each a size in `bytes`, between which Nix collects the garbage while it builds, none by
default. The daemon trusts the certificate authorities of the machine at
`/etc/ssl/certs/ca-certificates.crt`, where Nix looks for them.

The `registry` of the settings names the flakes that `nix` finds by their short names. An entry
states the name and the path of its flake, and, where the flake is locked, its content hash, the
time of its modification and its revision, which the registry states as `narHash`, `lastModified`
and `rev`; every entry matches its name exactly. The entries also form the search path of `nix` as
the session variable `NIX_PATH`, each as its name and its path. Beside Nix, the adapter offers
`nix-info` and the completions of Nix for bash and zsh.

It requires the host name of its flavor, since `cymenixos switch` reads `/etc/hostname` to find
the configuration of the machine in its flake. It offers its service in the channel `services` and
its programs, files, accounts and groups in the channel `root`.

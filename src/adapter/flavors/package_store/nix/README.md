# Nix

The adapter `nix` of the port `flavors.(flavor).package_store`. It runs the daemon of Nix as a
service, `nix_daemon`, and writes `/etc/nix/nix.conf` and `/etc/nix/registry.json` as one
directory. The public cache of Nix with its key comes before the `substituters` and `public_keys`
of the port. The daemon admits `root` and the groups `package_store` and
`package_store_administration` as its `allowed-users`, and trusts `root` and the group
`package_store_administration` alone. The adapter states both groups to the authorization as the
realizations of `package_store.use` and `package_store.administer`, so an account reaches the
daemon only through a grant, and its trust only through a grant that the operator acknowledges.

Its settings name its `experimental_features`, `nix-command` and `flakes` by default, its
`outputs`, `collection` by default or `retention` with every derivation the store keeps, its
`derivations`, `collection` by default, so a collection of the garbage removes every derivation no
root names itself, such as the derivation of a package a machine no longer builds, or `retention`
with every output the store keeps, its
`optimisation`, `manual_control` by default or `automation`, which joins identical files of the
store, and its `build`: the `account_count` of its build accounts, `nixbld1` to `nixbld32` by
default, which belong to the group `nixbld`, its `error`, `halt` by default or `continuation`,
which goes on with the other builds once a build fails, and its `substitution`, `machine` by
default or `remote_builder`, which lets a remote builder fetch from its own substituters. The daemon trusts the certificate authorities of the machine at
`/etc/ssl/certs/ca-certificates.crt`, where Nix looks for them.

The `registry` of the settings names the flakes that `nix` finds by their short names. An entry
states the name and the path of its flake, and, where the flake is locked, its content hash, the
time of its modification and its revision, which the registry states as `narHash`, `lastModified`
and `rev`; every entry matches its name exactly. The entries also form the search path of `nix` as
the session variable `NIX_PATH`, each as its name and its path. Beside Nix, the adapter offers
`nix-info` and the completions of Nix for bash.

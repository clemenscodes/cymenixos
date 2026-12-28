# transition_infrastructure_storage_closure_supply_network

The adapter of the port `closure_supply` that a stick with only the minimal closure uses: it builds
the derivation of the generation, which the stick contains with the closure of its derivations,
with `nix build --eval-store auto --store <root> <derivation>^*`, so the derivations travel from the
store of the stick into the store of the root and every path that store lacks is substituted or
built straight onto the disk, while every path it already contains is retained. The build logs of `nix`
reach the standard error of the installation while they run, so a long build is never silent, and
an error names the invocation and its status.

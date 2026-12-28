# transition_infrastructure_storage_closure_supply_store

The adapter of the port `closure_supply` that a stick with the whole closure uses: it copies every
path the store of the root lacks from the store of the running system into `<root>/nix/store` with
`cp --archive`. An error names the invocation and the standard error of `cp`.

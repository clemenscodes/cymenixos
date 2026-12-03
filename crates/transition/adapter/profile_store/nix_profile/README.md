# transition_adapter_profile_store_nix_profile

The adapter of the port `profile_store` over a profile of Nix in
`/nix/var/nix/profiles/cymenixos`: every generation is a link `machine-<ordinal>-link`, which keeps
it from the collection of garbage, and `machine` names the newest. A generation equal to the
newest adds no link.

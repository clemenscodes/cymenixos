# transition_infrastructure_profile_store_nix_profile

The adapter of the port `profile_store` over a profile of Nix in
`/nix/var/nix/profiles/cymenixos` below the root of the machine it receives, the running root or a
directory such as `/mnt`: every generation is a link `machine-<ordinal>-link`, which retains it from
the collection of garbage, and `machine` names the newest. A generation equal to the newest adds no
link. A generation that an older link already names, as after a roll-back, gets a new link as the
newest, and only then does its older link go, so its root never lapses and the profile names every
generation once. A profile that still names a generation twice lists it once, at the location of its
newest link.

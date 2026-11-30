# Checks

The gates of the new tree. Every gate reads `crates`, `docs`, `nix` and `src`, and the tree
`modules` is exempt until it goes. `docs/GATES.md` lists what each gate refuses, and
`default.nix` names every directory whose cases the gate `evaluation` runs.

# Source

The source of the repository `volume-driver` at one commit, fetched from GitHub as a derivation of
fixed output, from which `volume_driver` builds its image. A new commit of the repository takes its
`rev` and the `hash` of `nix flake prefetch github:clemenscodes/volume-driver/<rev>`, and
`volume_driver` takes the hash of its vendored crates where its `Cargo.lock` changed.

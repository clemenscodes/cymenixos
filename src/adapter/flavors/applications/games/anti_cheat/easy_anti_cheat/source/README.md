# Source

The source of the repository `runit-socket-activation` at one commit, fetched from GitHub as a
derivation of fixed output, from which `activation` and `notification` build their programs. A new
commit of the repository takes its `rev` and the `hash` of `nix flake prefetch
github:clemenscodes/runit-socket-activation/<rev>`, and `activation` and `notification` take the
`cargoHash` of its vendored crates where its `Cargo.lock` changed.

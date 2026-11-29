# The gates

`nix flake check --print-build-logs` runs every gate, and only its exit code says whether the tree
is green. A single gate runs as `nix build --no-link --print-build-logs
.#checks.x86_64-linux.<gate>`. Every gate reads `adapter`, `application`, `core`, `crates`, `docs`,
`nix` and `platform`, and the old tree is exempt until it goes.

| Gate | What it refuses |
|---|---|
| `boot` | a machine of the platform Linux that shows no login prompt on its serial console in QEMU within 120 seconds |
| `clippy` | a lint of clippy in a crate, with every lint of `all` and `pedantic` denied |
| `comment` | a comment in a Nix file, a shell script or a file of Rust |
| `core` | a Nix file below `core` that names `pkgs`, `packages`, `nixpkgs` or `lib` |
| `deadnix` | a binding or an argument that no code reads |
| `evaluation` | a case whose outcome differs from its expectation |
| `format` | a Nix file that alejandra would change |
| `readme` | a directory with a `default.nix` or a `Cargo.toml` and no `README.md` |
| `rust` | a test of a crate that fails, run by nextest while the executor of plans builds |
| `rustfmt` | a file of Rust that rustfmt would change |
| `transition` | a machine of the platform Linux in QEMU that does not switch to a second generation with `cymenixos switch` and back with `cymenixos roll-back` within 240 seconds |
| `statix` | an antipattern statix finds in a Nix file |
| `word` | a word that is wrong in every technical text, in any file |

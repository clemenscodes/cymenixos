# The gates

`nix flake check --print-build-logs` runs every gate, and only its exit code says whether the tree
is green. A single gate runs as `nix build --no-link --print-build-logs
.#checks.x86_64-linux.<gate>`. Every gate reads `application`, `core`, `docs` and `nix`, and the
old tree is exempt until it goes.

| Gate | What it refuses |
|---|---|
| `comment` | a comment in a Nix file or a shell script |
| `core` | a Nix file below `core` that names `pkgs`, `packages`, `nixpkgs` or `lib` |
| `deadnix` | a binding or an argument that no code reads |
| `evaluation` | a case whose outcome differs from its expectation |
| `format` | a Nix file that alejandra would change |
| `readme` | a directory with a `default.nix` and no `README.md` |
| `statix` | an antipattern statix finds in a Nix file |
| `word` | a word that is wrong in every technical text, in any file |

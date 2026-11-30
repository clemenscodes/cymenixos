# Crates

The workspace of the programs of CymenixOS, one family of crates beside the next: `lighting`, the
client of the lighting, `plan`, the executor of plans, `transition`, the command line `cymenixos`,
and `wrapper`, the wrapper of capabilities. `default.nix` builds the programs as pure packages from
the workspace, the crates with `Cargo.toml` and `Cargo.lock` at the root of the repository, and
leaves out the files that build them, so a change of a derivation never changes the source of a
program. It yields `lighting`, `plan` and `transition`, which the outputs of the flake and the
platform Linux take from here.

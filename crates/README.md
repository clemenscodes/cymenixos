# Crates

The workspace of the one program of CymenixOS, `cymenixos`, one family of crates beside the next:
`lighting`, the client of the lighting, `transition`, the command line `cymenixos` with the storage
of a machine, and `wrapper`, the wrapper of capabilities. The building blocks of domain driven
design come from the repository `ddd`. Every family but `transition` is a library its command line calls:
`cymenixos lighting`, and a copy of `cymenixos` started under another name for the wrapper. `default.nix` builds the program as a pure
package from the workspace, the crates with `Cargo.toml` and `Cargo.lock` at the root of the
repository, and takes only the files of Rust and the manifests of the crates, so a change of a
derivation or of a `README.md` never changes the source of the program, and no generation is built
anew for it. It yields `transition`, which the outputs of the flake and the platform
Linux take from here.

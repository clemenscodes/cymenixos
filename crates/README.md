# Crates

The workspace of the one program of CymenixOS, `cymenixos`, one family of crates beside the next:
`domain_driven_design`, the building blocks of domain driven design, `lighting`, the client of the
lighting, `plan`, the executor of plans, `transition`, the command line `cymenixos` with the
storage of a machine, and `wrapper`, the wrapper of capabilities. Every family but `transition`
is a library its command line calls: `cymenixos plan`, `cymenixos lighting`, and a copy of
`cymenixos` started under another name for the wrapper. `default.nix` builds the program as a pure
package from the workspace, the crates with `Cargo.toml` and `Cargo.lock` at the root of the
repository, and leaves out the files that build it, so a change of a derivation never changes the
source of the program. It yields `transition`, which the outputs of the flake and the platform
Linux take from here.

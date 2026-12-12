# Nix

The adapter `nix` of the port `flavors.(flavor).applications.package_manager`:
nix as the package manager of one user. It needs the store of packages of its flavor,
`flavors.(flavor).package_store`, whose daemon builds and keeps what the user installs. Its
interface names the command `nix`, with no desktop entry and no media types. The shell of the user
receives the alias `nix-repl-flake`, which evaluates the flake of the working directory in `nix
repl`.

The setting `machine.flake` names the directory of the flake of the machine, such as
`/home/clemens/.local/src/nani`. Once the flake is stated, the session of the user receives the
variable `FLAKE` with that directory, which `cymenixos switch` and `cymenixos boot` build from
when they receive no generation. Every user of nix receives `nom` and `nvd`, with which `cymenixos`
builds the machine generation as the user and compares it with the one that runs now, before it
switches to it with `sudo`.

The setting `machine.source` names the source of the flake, a tree of the store, such as the flake
of the machine copied into the store by its own configuration. Where both the flake and its source
are stated, the step `machine_configuration_checkout` of the activation of the home, the step
`linux.checkout` of the platform, copies the source to the directory of the flake as a writable
tree of the user, only while nothing exists there, so a freshly installed machine can switch with
`cymenixos switch` from its first login, and a checkout the user keeps stays as it is.

Where the flake is inside the home of the user, nix contributes it to the directories of the user,
`flavors.(flavor).applications.files.directories`, as `machine_configuration` by its path relative
to the home, which the shortcut `ne` of the manager of files opens. A flake outside the home, or no
flake, is no directory of the user.

The home of its user receives `.config/nix/nix.conf`, which nix reads after the configuration of
the machine. It includes every file of its `included_files` with `!include`, which nix skips while
the file is absent, such as a secret with the access tokens that let nix fetch private flakes.
The file `.config/nixpkgs/config.nix`, the only name nixpkgs reads in that directory, is the text
of `foreign_code/nixpkgs`, which adds NUR at a pinned revision to the packages through
`packageOverrides`.

Every activation of the home removes `.nix-defexpr` and `.nix-profile` once the home is placed,
the channels and the profile of the old ways of nix, which no home uses. `.cache/nix` survives a
boot of an ephemeral root.

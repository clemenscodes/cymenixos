# Nix

The adapter `nix` of the port `flavors.(flavor).applications.package_manager`: nix as the package
manager of one user. It needs the store of packages of its flavor,
`flavors.(flavor).package_store`, whose daemon builds and keeps what the user installs. Its interface names the command `nix`,
with no desktop entry and no media types.

The home of its user receives `.config/nix/nix.conf`, which nix reads after the configuration of
the machine. It includes every file of its `included_files` with `!include`, which nix skips while
the file is absent, such as a secret with the access tokens that let nix fetch private flakes.
The file `.config/nixpkgs` is the text of `foreign_code/nixpkgs`, which adds NUR at a pinned
revision to the packages through `packageOverrides`.

Every activation of the home removes `.nix-defexpr` and `.nix-profile` once the home is placed,
the channels and the profile of the old ways of nix, which no home uses. `.cache/nix` survives a
boot of an ephemeral root.

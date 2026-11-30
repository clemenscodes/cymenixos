{
  callPackage,
  lib,
}:
let
  inherit (lib.fileset) difference toSource unions;
  build_files = unions [
    ./default.nix
    ./README.md
    ./lighting/default.nix
    ./lighting/README.md
    ./plan/default.nix
    ./plan/README.md
    ./transition/default.nix
    ./transition/README.md
  ];
  crate_files = difference ./. build_files;
  workspace = {
    source = toSource {
      root = ../.;
      fileset = unions [
        ../Cargo.toml
        ../Cargo.lock
        crate_files
      ];
    };
    lock_file = ../Cargo.lock;
  };
in
{
  lighting = callPackage ./lighting { inherit workspace; };
  plan = callPackage ./plan { inherit workspace; };
  transition = callPackage ./transition { inherit workspace; };
}

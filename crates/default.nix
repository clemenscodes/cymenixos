{
  callPackage,
  lib,
}:
let
  inherit (lib.fileset) fileFilter toSource unions;
  crate_file = file: file.hasExt "rs" || file.name == "Cargo.toml";
  crate_files = fileFilter crate_file ./.;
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
  transition = callPackage ./transition { inherit workspace; };
}

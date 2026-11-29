{
  callPackage,
  lib,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
in {
  comment = callPackage ./comment {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}

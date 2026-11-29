{
  callPackage,
  lib,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["application" "core" "docs" "nix"]);
  };
  module_system = import ../../../core/module_system;
  cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
    "core/module_system/error"
    "core/module_system/cost"
    "core/module_system/type"
    "core/module_system/structure"
    "core/module_system/record"
    "core/module_system/filling"
    "core/module_system/adapter"
    "core/module_system/membership"
    "application/assembly"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  evaluation = callPackage ./evaluation {inherit cases;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}

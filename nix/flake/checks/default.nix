{
  callPackage,
  lib,
  packages,
}: let
  source = lib.fileset.toSource {
    root = ../../..;
    fileset = lib.fileset.unions (map (name: lib.fileset.maybeMissing (../../.. + "/${name}")) ["adapter" "application" "core" "crates" "docs" "nix" "platform"]);
  };
  core = import ../../../core;
  inherit (core) module_system;
  platform = import ../../../platform/linux {inherit core packages;};
  platform_cases = import ../../../platform/linux/tests {inherit core platform;};
  plan = callPackage ../packages/plan {};
  module_system_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit module_system;}) [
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
  core_cases = builtins.concatMap (name: import (../../.. + "/${name}/tests") {inherit core;}) [
    "core/authority"
    "core/authentication"
    "core/permission"
    "core/composition"
    "application/machine_assembly"
    "application/environment_assembly"
    "core/generation"
  ];
in {
  comment = callPackage ./comment {inherit source;};
  core = callPackage ./core {inherit source;};
  deadnix = callPackage ./deadnix {inherit source;};
  boot = callPackage ./boot {inherit core platform;};
  clippy = callPackage ./clippy {inherit plan;};
  evaluation = callPackage ./evaluation {cases = module_system_cases ++ core_cases ++ platform_cases;};
  rust = plan;
  rustfmt = callPackage ./rustfmt {inherit source;};
  transition = callPackage ./transition {inherit core packages platform;};
  format = callPackage ./format {inherit source;};
  readme = callPackage ./readme {inherit source;};
  statix = callPackage ./statix {inherit source;};
  word = callPackage ./word {inherit source;};
}

{
  callPackage,
  lib,
  packages,
}:
let
  inherit (builtins)
    concatMap
    filter
    functionArgs
    intersectAttrs
    toString
    ;
  inherit (lib)
    hasInfix
    hasSuffix
    removePrefix
    removeSuffix
    ;
  inherit (lib.filesystem) listFilesRecursive;
  inherit (lib.fileset) maybeMissing toSource unions;
  repository = ../../..;
  repository_path = name: repository + "/${name}";
  source_names = [
    "crates"
    "docs"
    "nix"
    "src"
  ];
  source_part = name: maybeMissing (repository_path name);
  source = toSource {
    root = repository;
    fileset = unions (map source_part source_names);
  };
  core = import (repository_path "src/core");
  inherit (core) module_system;
  platform = import (repository_path "src/adapter/platform/linux") {
    inherit core packages;
  };
  inherit (platform) plan_program;
  machine_run = callPackage ../machine_run { inherit core; };
  case_arguments = {
    inherit (platform) cymenixos;
    inherit
      core
      machine_run
      module_system
      packages
      platform
      ;
  };
  directory_cases =
    name:
    let
      cases = import (repository_path "${name}/tests");
      declared_arguments = intersectAttrs (functionArgs cases) case_arguments;
    in
    cases declared_arguments;
  case_suffix = "/tests/default.nix";
  repository_text = toString repository;
  repository_name = file: removePrefix "${repository_text}/" (toString file);
  case_directory = file: removeSuffix case_suffix (repository_name file);
  nested_case = file: hasInfix "/tests/" (case_directory file);
  foreign_case = file: hasInfix "/foreign_code/" (repository_name file);
  case_file =
    file:
    hasSuffix case_suffix (toString file)
    && !(nested_case file)
    && !(foreign_case file);
  source_files = listFilesRecursive (repository_path "src");
  case_files = filter case_file source_files;
  source_case_directories = map case_directory case_files;
  case_directories = source_case_directories ++ [
    "nix/flake/machine_run"
  ];
in
{
  comment = callPackage ./comment { inherit source; };
  core = callPackage ./core { inherit source; };
  deadnix = callPackage ./deadnix { inherit source; };
  bios_boot = callPackage ./bios_boot {
    inherit machine_run packages platform;
  };
  boot = callPackage ./boot { inherit machine_run platform; };
  btrfs_root = callPackage ./btrfs_root {
    inherit
      core
      machine_run
      packages
      platform
      ;
  };
  consumer = callPackage ./consumer { inherit machine_run platform; };
  desktop = callPackage ./desktop {
    inherit
      core
      machine_run
      packages
      platform
      ;
  };
  clippy = callPackage ./clippy { plan = plan_program; };
  environment = callPackage ./environment {
    inherit
      core
      machine_run
      packages
      platform
      ;
  };
  evaluation = callPackage ./evaluation {
    cases = concatMap directory_cases case_directories;
  };
  optical_boot = callPackage ./optical_boot {
    inherit
      core
      machine_run
      packages
      platform
      ;
  };
  rust = plan_program;
  rustfmt = callPackage ./rustfmt { inherit source; };
  preferences = callPackage ./preferences {
    inherit
      core
      machine_run
      platform
      ;
  };
  remote_stream = callPackage ./remote_stream {
    inherit
      core
      machine_run
      packages
      platform
      ;
  };
  seat = callPackage ./seat {
    inherit
      core
      machine_run
      packages
      platform
      ;
  };
  session = callPackage ./session {
    inherit
      core
      machine_run
      packages
      platform
      ;
  };
  transition = callPackage ./transition {
    inherit
      core
      machine_run
      packages
      platform
      ;
  };
  format = callPackage ./format {
    inherit source;
    formatter = callPackage ../formatter { };
  };
  line = callPackage ./line { inherit source; };
  readme = callPackage ./readme { inherit source; };
  statix = callPackage ./statix { inherit source; };
  word = callPackage ./word { inherit source; };
}

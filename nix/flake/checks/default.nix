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
  inherit (platform) transition_program;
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
  zfs_installation = callPackage ./zfs_installation {
    inherit core machine_run platform;
  };
  usb_installation_set = callPackage ./usb_installation {
    inherit machine_run platform;
  };
  bios_installation_set = callPackage ./bios_installation {
    inherit machine_run platform;
  };
  libreboot_installation_set = callPackage ./libreboot_installation {
    inherit machine_run platform;
  };
in
{
  comment = callPackage ./comment { inherit source; };
  core = callPackage ./core { inherit source; };
  deadnix = callPackage ./deadnix { inherit source; };
  bios_boot = callPackage ./bios_boot {
    inherit machine_run packages platform;
  };
  boot = callPackage ./boot { inherit machine_run platform; };
  rescue_shell = callPackage ./rescue_shell { inherit machine_run platform; };
  network_wake = callPackage ./network_wake { inherit machine_run platform; };
  secure_boot = callPackage ./secure_boot { inherit machine_run platform; };
  card_unlock = callPackage ./card_unlock { inherit core machine_run platform; };
  mbr_boot = callPackage ./mbr_boot {
    inherit machine_run packages platform;
  };
  grub_hybrid_boot = callPackage ./grub_hybrid_boot {
    inherit machine_run packages platform;
  };
  hybrid_boot = callPackage ./hybrid_boot {
    inherit machine_run packages platform;
  };
  uefi_boot = callPackage ./uefi_boot {
    inherit machine_run packages platform;
  };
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
  clippy = callPackage ./clippy { cymenixos = transition_program; };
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
  boot_growth = callPackage ./boot_growth {
    inherit core machine_run platform;
  };
  flash_signed_boot = callPackage ./flash_signed_boot {
    inherit machine_run platform;
  };
  flash_protection = callPackage ./flash_protection {
    inherit machine_run platform;
  };
  flash_rescue = callPackage ./flash_rescue {
    inherit machine_run platform;
  };
  kexec_deployment = callPackage ./kexec_deployment {
    inherit core machine_run platform;
  };
  remote_unlock = callPackage ./remote_unlock {
    inherit core machine_run platform;
  };
  installation = callPackage ./installation {
    inherit core machine_run platform;
  };
  storage_migration = callPackage ./storage_migration {
    inherit core machine_run platform;
  };
  storage_preservation = callPackage ./storage_preservation {
    inherit core machine_run platform;
  };
  storage_overwrite = callPackage ./storage_overwrite {
    inherit core machine_run platform;
  };
  nvme_installation = callPackage ./nvme_installation {
    inherit core machine_run platform;
  };
  usb_installation = usb_installation_set.rehearsal;
  usb_installation_image = usb_installation_set.image;
  zfs_installation_1 = zfs_installation {
    disk_count = 1;
    layout = null;
  };
  zfs_installation_3 = zfs_installation {
    disk_count = 3;
    layout = "raidz1";
  };
  zfs_installation_1_encrypted = zfs_installation {
    disk_count = 1;
    layout = null;
    encryption = true;
  };
  zfs_installation_3_encrypted = zfs_installation {
    disk_count = 3;
    layout = "raidz1";
    encryption = true;
  };
  bios_installation = bios_installation_set.rehearsal;
  bios_installation_image = bios_installation_set.image;
  libreboot_installation = libreboot_installation_set.rehearsal;
  libreboot_installation_image = libreboot_installation_set.image;
  storage_plan = callPackage ./storage_plan {
    inherit core machine_run platform;
  };
  optical_boot = callPackage ./optical_boot {
    inherit
      core
      machine_run
      packages
      platform
      ;
  };
  rust = transition_program;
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

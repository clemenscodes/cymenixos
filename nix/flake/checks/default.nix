{
  nixpkgs,
  flake,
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
    inherit core nixpkgs flake;
  };
  inherit (platform) packages;
  inherit (packages) callPackage lib;
  inherit (platform.packages) cymenixos;
  inherit (platform) emulation;
  case_arguments = {
    inherit (platform) cymenixos;
    inherit
      core
      emulation
      module_system
      nixpkgs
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
  case_directories = map case_directory case_files;
  zfs_installation = callPackage ./zfs_installation {
    inherit core emulation platform;
  };
  usb_installation_set = callPackage ./usb_installation {
    inherit emulation platform;
  };
  bios_installation_set = callPackage ./bios_installation {
    inherit emulation platform;
  };
  libreboot_installation_set = callPackage ./libreboot_installation {
    inherit emulation platform;
  };
in
{
  comment = callPackage ./comment { inherit source; };
  core = callPackage ./core { inherit source; };
  deadnix = callPackage ./deadnix { inherit source; };
  bios_boot = callPackage ./bios_boot {
    inherit emulation packages platform;
  };
  boot = callPackage ./boot { inherit emulation platform; };
  rescue_shell = callPackage ./rescue_shell { inherit emulation platform; };
  network_wake = callPackage ./network_wake { inherit emulation platform; };
  secure_boot = callPackage ./secure_boot { inherit emulation platform; };
  card_unlock = callPackage ./card_unlock { inherit core emulation platform; };
  tpm_sealing = callPackage ./tpm_sealing { inherit core emulation platform; };
  memory_stick = callPackage ./memory_stick { inherit emulation platform; };
  copy_installation = callPackage ./copy_installation {
    inherit core emulation platform;
  };
  mbr_boot = callPackage ./mbr_boot {
    inherit emulation packages platform;
  };
  grub_hybrid_boot = callPackage ./grub_hybrid_boot {
    inherit emulation packages platform;
  };
  hybrid_boot = callPackage ./hybrid_boot {
    inherit emulation packages platform;
  };
  uefi_boot = callPackage ./uefi_boot {
    inherit emulation packages platform;
  };
  btrfs_root = callPackage ./btrfs_root {
    inherit
      core
      emulation
      packages
      platform
      ;
  };
  consumer = callPackage ./consumer { inherit emulation platform flake; };
  desktop = callPackage ./desktop {
    inherit
      core
      emulation
      packages
      platform
      ;
  };
  clippy = callPackage ./clippy { inherit cymenixos; };
  environment = callPackage ./environment {
    inherit
      core
      emulation
      packages
      platform
      ;
  };
  evaluation = callPackage ./evaluation {
    cases = concatMap directory_cases case_directories;
  };
  boot_growth = callPackage ./boot_growth {
    inherit core emulation platform;
  };
  flash_signed_boot = callPackage ./flash_signed_boot {
    inherit emulation platform;
  };
  flash_protection = callPackage ./flash_protection {
    inherit emulation platform;
  };
  flash_rescue = callPackage ./flash_rescue {
    inherit emulation platform;
  };
  kexec_deployment = callPackage ./kexec_deployment {
    inherit core emulation platform;
  };
  remote_unlock = callPackage ./remote_unlock {
    inherit core emulation platform;
  };
  installation = callPackage ./installation {
    inherit core emulation platform;
  };
  storage_migration = callPackage ./storage_migration {
    inherit core emulation platform;
  };
  storage_preservation = callPackage ./storage_preservation {
    inherit core emulation platform;
  };
  storage_overwrite = callPackage ./storage_overwrite {
    inherit core emulation platform;
  };
  nvme_installation = callPackage ./nvme_installation {
    inherit core emulation platform;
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
    inherit core emulation platform;
  };
  optical_boot = callPackage ./optical_boot {
    inherit
      core
      emulation
      packages
      platform
      ;
  };
  rust = cymenixos;
  rustfmt = callPackage ./rustfmt { inherit source; };
  preferences = callPackage ./preferences {
    inherit
      core
      emulation
      platform
      ;
  };
  remote_stream = callPackage ./remote_stream {
    inherit
      core
      emulation
      packages
      platform
      ;
  };
  seat = callPackage ./seat {
    inherit
      core
      emulation
      packages
      platform
      ;
  };
  session = callPackage ./session {
    inherit
      core
      emulation
      packages
      platform
      ;
  };
  transition = callPackage ./transition {
    inherit
      core
      emulation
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

{
  nixpkgs,
  flake,
}:
let
  inherit (builtins)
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
  crate_source = toSource {
    root = repository;
    fileset = unions [
      (repository_path "Cargo.toml")
      (repository_path "crates")
    ];
  };
  core = import (repository_path "src/core");
  inherit (core) module_system;
  platform =
    import (repository_path "src/adapter/system/platform/linux/library")
      {
        inherit core nixpkgs flake;
      };
  inherit (platform) packages;
  inherit (packages) callPackage lib;
  inherit (platform.packages) cymenixos;
  inherit (platform) emulation;
  fixture = import (repository_path "src/adapter/flavors/tests/fixture") {
    inherit (platform) cymenixos;
    inherit platform;
  };
  grub_menu = repository_path "src/adapter/system/startup/bootloader/grub/menu";
  pools = repository_path "src/adapter/system/storage/pools";
  vfat_declaration = pools + "/partitions/filesystem/declarations/vfat";
  yubikey = repository_path "src/adapter/flavors/security/tokens/hardware_token/yubikey";
  key_agent = repository_path "src/adapter/flavors/applications/keys/agent/gnupg";
  forwarded_signature = callPackage (key_agent + "/forwarded_signature") {
    agent_names = [ ];
  };
  board_image = repository_path "src/adapter/system/hardware/firmware/flash/coreboot/board_image";
  tree_fixture =
    import (repository_path "src/core/module_system/tree/tests/fixture")
      {
        inherit module_system;
      };
  recursion_fixture =
    import (repository_path "src/core/module_system/recursion/tests/fixture")
      { inherit module_system; };
  case_arguments = {
    inherit (platform) cymenixos;
    inherit
      core
      emulation
      fixture
      module_system
      nixpkgs
      packages
      platform
      recursion_fixture
      tree_fixture
      ;
  };
  directory_cases =
    name:
    let
      cases = import (repository_path "${name}/tests");
      declared_arguments = intersectAttrs (functionArgs cases) case_arguments;
    in
    cases declared_arguments;
  directory_record = directory: {
    inherit directory;
    cases = directory_cases directory;
  };
  machine = callPackage ./machine {
    inherit
      core
      emulation
      packages
      platform
      ;
  };
  finish_program =
    script:
    packages.writeShellApplication {
      name = "finish";
      runtimeInputs = [ packages.coreutils ];
      runtimeEnv.RESTART_DELAY = "600";
      text = builtins.readFile (repository_path script);
    };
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
  usb_installation_set = callPackage ./usb_installation {
    inherit emulation platform;
  };
  bios_installation_set = callPackage ./bios_installation {
    inherit emulation platform;
  };
  minimal = callPackage ./minimal { inherit emulation platform; };
  hotel_login =
    course:
    callPackage ./hotel_login {
      inherit
        course
        emulation
        packages
        platform
        ;
    };
  deploy_rehearsal = callPackage ./deploy_rehearsal {
    inherit core emulation packages;
  };
  libreboot_installation_set = callPackage ./libreboot_installation {
    inherit emulation platform;
  };
in
{
  card_race = callPackage ./card_race { inherit cymenixos; };
  start_list = packages.callPackage ./start_list { inherit repository_path; };
  silent_device = packages.callPackage ./silent_device {
    inherit repository_path;
  };
  key_enrollment = packages.callPackage ./key_enrollment {
    inherit repository_path;
    enrollment_program =
      (import (grub_menu + "/enrollment")
        {
          inherit packages;
          inherit (cymenixos.linux) process;
        }
        {
          certificates = [ ];
          digests = [ ];
          exchange_keys = [ ];
          platform_key = null;
        }
      ).program;
  };
  image_signature = packages.callPackage ./image_signature {
    image_signature = yubikey + "/image_signature";
    unsigned_image = "${packages.edk2-uefi-shell}/shell.efi";
    update_verification = packages.callPackage (
      grub_menu + "/enrollment/platform_update/verification"
    ) { };
  };
  signature_race = callPackage ./signature_race {
    inherit forwarded_signature;
  };
  card_insertion = callPackage ./card_insertion {
    inherit forwarded_signature packages;
    card_pinentry = key_agent + "/card_pinentry";
  };
  battery_charge = callPackage ./battery_charge {
    charge_program = packages.writeShellApplication {
      name = "battery-charge";
      runtimeInputs = [ packages.coreutils ];
      text = builtins.readFile (
        repository_path "src/adapter/flavors/hardware/battery/thinkpad/charge.sh"
      );
    };
  };
  clock_synchronization = callPackage ./clock_synchronization {
    inherit emulation packages platform;
  };
  comment = callPackage ./comment { inherit source; };
  core = callPackage ./core { inherit source; };
  deadnix = callPackage ./deadnix { inherit source; };
  clippy = callPackage ./clippy { inherit cymenixos; };
  evaluation = callPackage ./evaluation {
    directories = map directory_record case_directories;
  };
  deployment_wait = callPackage ./deployment_wait { inherit cymenixos; };
  inherit
    deploy_rehearsal
    machine
    minimal
    ;
  hotel_login_disconnection = hotel_login "disconnection";
  hotel_login_window = hotel_login "window";
  fortnite_parameters = callPackage ./fortnite_parameters {
    inherit repository_path;
  };
  nixos_paths = callPackage ./nixos_paths { inherit (machine) generation; };
  absent_disk = callPackage ./absent_disk { inherit core emulation packages; };
  boot_file_repair = callPackage ./boot_file_repair {
    environment_block = grub_menu + "/environment_block";
    vfat_repair = vfat_declaration + "/repair";
  };
  memory_stick = callPackage ./memory_stick { inherit emulation platform; };
  step_necessity = callPackage ./step_necessity { inherit core packages; };
  systemd = callPackage ./systemd { inherit (machine) generation; };
  explanation = callPackage ./explanation {
    inherit cymenixos;
    inherit (machine) generation;
  };
  flash_measurement = callPackage ./flash_measurement {
    inherit board_image;
    inherit (platform) cymenixos;
    unlocking = repository_path "src/adapter/system/storage/unlocking";
  };
  flash_protection = callPackage ./flash_protection {
    inherit board_image;
    inherit emulation platform;
  };
  usb_installation = usb_installation_set.rehearsal;
  usb_installation_image = usb_installation_set.image;
  bios_installation = bios_installation_set.rehearsal;
  bios_installation_image = bios_installation_set.image;
  libreboot_installation = libreboot_installation_set.rehearsal;
  libreboot_installation_image = libreboot_installation_set.image;
  restart_delay = callPackage ./restart_delay {
    finish_programs = map finish_program [
      "src/adapter/flavors/startup/init/runit/finish.sh"
      "src/adapter/flavors/session/account_services/runit/finish.sh"
    ];
  };
  rust = cymenixos;
  rustfmt = callPackage ./rustfmt { inherit source; };
  format = callPackage ./format {
    inherit source;
    formatter = callPackage ../formatter { };
  };
  layer = callPackage ./layer { source = crate_source; };
  line = callPackage ./line { inherit source; };
  readme = callPackage ./readme { inherit source; };
  statix = callPackage ./statix { inherit source; };
  word = callPackage ./word { inherit source; };
}

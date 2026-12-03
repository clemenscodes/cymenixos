{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages)
    coreutils
    lib
    nix-output-monitor
    nvd
    stdenv
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    hasPrefix
    optional
    optionals
    removePrefix
    ;
  inherit (stdenv.hostPlatform) system;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  inherit (ports.flavors.applications.files) directories;
  inherit (cymenixos.linux) checkout;
  flake_evaluation_command = "nix repl --expr \"builtins.getFlake \\\"$PWD\\\"\"";
  inclusion_line = file: "!include ${file}\n";
  machine_settings = structure "package manager nix machine" {
    flake = field (type.option type.text) { default = null; };
    name = field (type.option type.text) { default = null; };
    source = field (type.option type.text) { default = null; };
  };
  host_name_line =
    name:
    if name == null then
      "host_name=\"$(cat /etc/hostname)\""
    else
      "host_name=${escapeShellArg name}";
  machine_program =
    machine: program_name: request:
    writeShellApplication {
      name = program_name;
      runtimeInputs = [
        coreutils
        nix-output-monitor
        nvd
      ];
      text = ''
        flake=${escapeShellArg machine.flake}
        ${host_name_line machine.name}
        directory="$(mktemp --directory)"
        trap 'rm --recursive --force "$directory"' EXIT
        generation_link="$directory/generation"
        attribute="machines.${system}.$host_name.generation"
        nom build "$flake#$attribute" --out-link "$generation_link" \
          --accept-flake-config "$@"
        machine_generation="$(readlink --canonicalize "$generation_link")"
        running_link="/run/cymenixos/generation"
        if [ -L "$running_link" ]; then
          flavor_generation="$(readlink "$running_link")"
          flavor_directory="$(dirname "$flavor_generation")"
          running_generation="$(dirname "$flavor_directory")"
          nvd diff "$running_generation" "$machine_generation"
        fi
        status=0
        sudo cymenixos ${request} "$machine_generation" || status=$?
        if [ "$status" = 3 ]; then
          echo "${program_name}: reboot required, run sw-boot" >&2
        fi
        exit "$status"
      '';
    };
  machine_programs = machine: [
    (machine_program machine "sw" "switch")
    (machine_program machine "sw-user" "switch")
    (machine_program machine "sw-boot" "boot")
  ];
  flake_variable = flake: {
    name = "FLAKE";
    value = flake;
  };
  machine_configuration_name = "machine_configuration";
in
adapter {
  port = ports.flavors.applications.package_manager;
  name = "nix";
  dependencies.package_store = type.adapter ports.flavors.package_store;
  receivers = [
    preferences
    shell
    directories
  ];
  settings = structure "package manager nix" {
    included_files = structure.list_field type.text;
    machine = field machine_settings { default = { }; };
  };
  implementation =
    { settings, entries, ... }:
    let
      inherit (settings) included_files machine;
      flake_presence = machine.flake != null;
      programs = optionals flake_presence (machine_programs machine);
      variables = optionals flake_presence [ (flake_variable machine.flake) ];
      home = account_home entries.user;
      home_prefix = "${home}/";
      home_flake_presence = flake_presence && hasPrefix home_prefix machine.flake;
      machine_collection = {
        name = machine_configuration_name;
        path = removePrefix home_prefix machine.flake;
      };
      collections = optional home_flake_presence machine_collection;
      checkout_presence = flake_presence && machine.source != null;
      checkout_step = checkout {
        inherit packages;
        name = "${machine_configuration_name}_checkout";
        target = machine.flake;
        inherit (machine) source;
      };
      checkout_steps = optional checkout_presence checkout_step;
      cleanup_arguments = [
        "--recursive"
        "--force"
        "${home}/.nix-defexpr"
        "${home}/.nix-profile"
      ];
      cleanup_step =
        process.program_step "nix_profile_cleanup" "${coreutils}/bin/rm"
          cleanup_arguments
          [ ];
      configuration_text = concatMapStrings inclusion_line included_files;
      configuration = writeText "nix.conf" configuration_text;
    in
    {
      interface.application = {
        command = "nix";
        desktop_entry = null;
        media_types = [ ];
      };
      contributions = [
        (contribution shell { aliases."nix-repl-flake" = flake_evaluation_command; })
        (contribution preferences {
          inherit programs;
          session.variables = variables;
          files = [
            {
              path = ".config/nix/nix.conf";
              source = "${configuration}";
            }
            {
              path = ".config/nixpkgs";
              source = "${./foreign_code/nixpkgs}";
            }
          ];
          activation.steps = [ cleanup_step ] ++ checkout_steps;
          persistence.directories = [ ".cache/nix" ];
        })
        (contribution directories { inherit collections; })
      ];
    };
}

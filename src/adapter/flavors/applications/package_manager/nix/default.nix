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
    writeText
    ;
  inherit (lib)
    concatMapStrings
    concatStrings
    hasPrefix
    mapAttrsToList
    optional
    optionals
    removePrefix
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.session) shell;
  inherit (ports.flavors.applications.files) directories;
  inherit (cymenixos.linux) checkout;
  inclusion_line = file: "!include ${file}\n";
  option_line = name: value: "${name} = ${value}\n";
  package_set = structure "package manager nix package set" {
    configuration = field (type.option type.text) { default = null; };
  };
  machine_settings = structure "package manager nix machine" {
    flake = field (type.option type.text) { default = null; };
    source = field (type.option type.text) { default = null; };
  };
  update_programs = [
    nix-output-monitor
    nvd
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
    configuration = field (type.map type.text) { default = { }; };
    machine = field machine_settings { default = { }; };
    package_set = field package_set { default = { }; };
    aliases = field (type.map type.text) { default = { }; };
  };
  implementation =
    {
      settings,
      entries,
      node,
      ...
    }:
    let
      inherit (settings)
        aliases
        configuration
        included_files
        machine
        package_set
        ;
      flake_presence = machine.flake != null;
      programs = update_programs;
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
      option_lines = concatStrings (mapAttrsToList option_line configuration);
      inclusion_lines = concatMapStrings inclusion_line included_files;
      configuration_file = writeText "nix.conf" (option_lines + inclusion_lines);
      package_set_files = optional (package_set.configuration != null) {
        path = ".config/nixpkgs/config.nix";
        source = package_set.configuration;
      };
    in
    {
      interface.default = node.default_package_manager == entries.adapter;
      interface.application = {
        command = "nix";
        desktop_entry = null;
        media_types = [ ];
      };
      contributions = [
        (contribution shell { inherit aliases; })
        (contribution preferences {
          inherit programs;
          session.variables = variables;
          files = [
            {
              path = ".config/nix/nix.conf";
              source = "${configuration_file}";
            }
          ]
          ++ package_set_files;
          activation.steps = [ cleanup_step ] ++ checkout_steps;
          persistence.directories = [ ".cache/nix" ];
        })
        (contribution directories { inherit collections; })
      ];
    };
}

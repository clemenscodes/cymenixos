{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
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
    concatStrings
    hasPrefix
    mapAttrsToList
    optional
    optionalString
    optionals
    removePrefix
    ;
  inherit (structure) field;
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
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  settings = structure "package manager nix" {
    access_tokens = field (type.option cymenixos.secrets.structures.secret) {
      default = null;
    };
    configuration = field (type.map type.text) { default = { }; };
    machine = field machine_settings { default = { }; };
    package_set = field package_set { default = { }; };
    aliases = field (type.map type.text) { default = { }; };
  };
  implementation =
    {
      dependencies,
      settings,
      entries,
      node,
      ...
    }:
    let
      inherit (settings)
        aliases
        access_tokens
        configuration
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
      checkout_invocation = checkout {
        inherit packages;
        target = machine.flake;
        inherit (machine) source;
      };
      checkout_invocations = optional checkout_presence checkout_invocation;
      cleanup_arguments = [
        "--recursive"
        "--force"
        "${home}/.nix-defexpr"
        "${home}/.nix-profile"
      ];
      cleanup_invocation = process.invocation "${coreutils}/bin/rm" cleanup_arguments;
      option_lines = concatStrings (mapAttrsToList option_line configuration);
      token_presence = access_tokens != null;
      token_secret = cymenixos.secrets.reading {
        publications = dependencies.secrets;
        path = [
          "adapters"
          "nix"
          "access_tokens"
        ];
        owner = entries.user;
        name = "nix/access_tokens";
        source = access_tokens;
      };
      inclusion_lines = optionalString token_presence (
        inclusion_line token_secret.path
      );
      configuration_file = writeText "nix.conf" (option_lines + inclusion_lines);
      package_set_files = optional (package_set.configuration != null) {
        path = ".config/nixpkgs/config.nix";
        source = package_set.configuration;
      };
    in
    {
      errors = optionals token_presence token_secret.errors;
      interface = {
        default_selection = node.default_package_manager == entries.adapter;
        inherit aliases collections;
        application = {
          command = "nix";
          media_types = [ ];
        };
        realization = {
          home = [
            {
              inherit programs;
              session.variables = variables;
              files = [
                {
                  path = ".config/nix/nix.conf";
                  source = "${configuration_file}";
                }
              ]
              ++ package_set_files;
              activation = [ cleanup_invocation ] ++ checkout_invocations;
              persistence.directories = [ ".cache/nix" ];
              secrets = optional token_presence token_secret.offer;
            }
          ];
        };
      };
    };
}

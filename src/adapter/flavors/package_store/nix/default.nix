{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep genList toJSON;
  inherit (cymenixos)
    adapter
    contribution
    permission
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    gzip
    lib
    linkFarm
    nix
    nix-bash-completions
    nix-info
    openssh
    writeText
    xz
    ;
  inherit (lib)
    boolToString
    concatLines
    filterAttrs
    optional
    ;
  inherit (structure) field list_field;
  group_names = {
    use = "package_store";
    administer = "package_store_administration";
  };
  group_realization = action: {
    resource_name = permission.resources.package_store.name;
    actions = [ action ];
    group = group_names.${action};
  };
  realizations = map group_realization [
    "use"
    "administer"
  ];
  allowed_users = [
    "root"
    "@${group_names.use}"
    "@${group_names.administer}"
  ];
  trusted_users = [
    "root"
    "@${group_names.administer}"
  ];
  registry_entry = structure "registry entry" {
    name = field type.text { };
    path = field type.text { };
    content_hash = field (type.option type.text) { default = null; };
    modification_time = field (type.option type.integer) { default = null; };
    revision = field (type.option type.text) { default = null; };
  };
  error_reactions = type.enumeration [
    "halt"
    "continuation"
  ];
  substitution_places = type.enumeration [
    "machine"
    "remote_builder"
  ];
  retention_states = type.enumeration [
    "collection"
    "retention"
  ];
  optimisation_modes = type.enumeration [
    "manual_control"
    "automation"
  ];
  build_settings = structure "nix build" {
    account_count = field type.integer { default = 32; };
    error = field error_reactions { default = "halt"; };
    substitution = field substitution_places { default = "machine"; };
  };
  presence = _: value: value != null;
  list_line = name: values: "${name} = ${concatStringsSep " " values}";
  build_account = index: {
    name = "nixbld${toString (index + 1)}";
    groups = [ "nixbld" ];
  };
  registry_flake = entry: {
    from = {
      type = "indirect";
      id = entry.name;
    };
    to = filterAttrs presence {
      type = "path";
      inherit (entry) path;
      narHash = entry.content_hash;
      lastModified = entry.modification_time;
      rev = entry.revision;
    };
    exact = true;
  };
  search_path = entry: "${entry.name}=${entry.path}";
  program_directory = package: "${package}/bin";
  daemon_path = concatStringsSep ":" (
    map program_directory [
      nix
      openssh
      gzip
      xz
    ]
  );
  daemon_invocation = process.invocation "${nix}/bin/nix-daemon" [ "--daemon" ];
  daemon_service = {
    name = "nix_daemon";
    log.name = "nix_daemon";
    invocation = daemon_invocation // {
      environment.PATH = daemon_path;
    };
  };
  cache_address = "https://cache.nixos.org/";
  cache_key = "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY=";
in
adapter {
  port = ports.flavors.package_store;
  name = "nix";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
    ports.flavors.security.authorization
  ];
  settings = structure "nix" {
    experimental_features = field (type.list type.text) {
      default = [
        "nix-command"
        "flakes"
      ];
    };
    build = field build_settings { default = { }; };
    outputs = field retention_states { default = "collection"; };
    derivations = field retention_states { default = "collection"; };
    optimisation = field optimisation_modes { default = "manual_control"; };
    registry = list_field registry_entry;
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (settings)
        build
        derivations
        optimisation
        outputs
        registry
        ;
      build_accounts = genList build_account build.account_count;
      automatic_optimisation = boolToString (optimisation == "automation");
      builder_substitution = build.substitution == "remote_builder";
      remote_substitution = boolToString builder_substitution;
      error_continuation = boolToString (build.error == "continuation");
      output_retention = boolToString (outputs == "retention");
      derivation_retention = boolToString (derivations == "retention");
      registry_file = writeText "registry.json" (toJSON {
        version = 2;
        flakes = map registry_flake registry;
      });
      path_variable = {
        name = "NIX_PATH";
        value = concatStringsSep ":" (map search_path registry);
      };
      registry_presence = registry != [ ];
      search_path_variables = optional registry_presence path_variable;
      configuration_lines = [
        (list_line "allowed-users" allowed_users)
        "auto-optimise-store = ${automatic_optimisation}"
        "build-users-group = nixbld"
        "builders-use-substitutes = ${remote_substitution}"
        "cores = 0"
        (list_line "experimental-features" settings.experimental_features)
        "flake-registry = /etc/nix/registry.json"
        "keep-going = ${error_continuation}"
        "keep-derivations = ${derivation_retention}"
        "keep-outputs = ${output_retention}"
        "max-jobs = auto"
        "require-sigs = true"
        "sandbox = true"
        "sandbox-fallback = false"
        (list_line "substituters" ([ cache_address ] ++ node.substituters))
        (list_line "trusted-public-keys" ([ cache_key ] ++ node.public_keys))
        (list_line "trusted-users" trusted_users)
      ];
      configuration_text = concatLines configuration_lines;
      configuration = writeText "nix.conf" configuration_text;
      configuration_directory = linkFarm "nix-configuration" [
        {
          name = "nix.conf";
          path = configuration;
        }
        {
          name = "registry.json";
          path = registry_file;
        }
      ];
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [ daemon_service ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [
            nix
            nix-info
            nix-bash-completions
          ];
          session_variables = search_path_variables;
          configuration_files = [
            {
              path = "/etc/nix";
              source = "${configuration_directory}";
            }
          ];
          service_accounts = build_accounts;
          groups = [
            group_names.use
            group_names.administer
          ];
        })
        (contribution ports.flavors.security.authorization {
          inherit realizations;
        })
      ];
    };
}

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
    optionals
    ;
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process.structures) duration;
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
  fallback_permissions = type.enumeration [
    "permission"
    "refusal"
  ];
  substitution_fallbacks = type.enumeration [
    "omission"
    "building"
  ];
  sandbox_settings = structure "nix sandbox" {
    fallback = field fallback_permissions { default = "permission"; };
  };
  build_settings = structure "nix build" {
    account_count = field type.integer { default = 32; };
    error = field error_reactions { default = "halt"; };
    substitution = field substitution_places { default = "machine"; };
    sandbox = field sandbox_settings { default = { }; };
  };
  size = structure "size" {
    bytes = field type.integer { };
  };
  free_space_settings = structure "nix free space" {
    minimum = option_field size;
    maximum = option_field size;
  };
  substitution_settings = structure "nix substitution" {
    fallback = field substitution_fallbacks { default = "omission"; };
    timeout = option_field duration;
  };
  presence = _: value: value != null;
  list_line = name: values: "${name} = ${concatStringsSep " " values}";
  sandbox_values = {
    isolation = "true";
    relaxation = "relaxed";
    omission = "false";
  };
  absence_mark = value: if value == null then "-" else value;
  list_mark = values: if values == [ ] then "-" else concatStringsSep "," values;
  build_machine_line =
    machine:
    let
      jobs_text = if machine.jobs == null then null else toString machine.jobs;
    in
    concatStringsSep " " [
      machine.address
      (list_mark machine.systems)
      (absence_mark machine.key)
      (absence_mark jobs_text)
      "1"
      (list_mark machine.features)
    ];
  size_line =
    name: value: optional (value != null) "${name} = ${toString value.bytes}";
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
  daemon_path =
    package:
    concatStringsSep ":" (
      map program_directory [
        package
        openssh
        gzip
        xz
      ]
    );
  daemon_service = package: {
    name = "nix_daemon";
    log.name = "nix_daemon";
    invocation = process.invocation "${package}/bin/nix-daemon" [ "--daemon" ] // {
      environment.PATH = daemon_path package;
    };
  };
  day = 86400000;
  age_arguments =
    age:
    optionals (age != null) [
      "--delete-older-than"
      "${toString (age.milliseconds / day)}d"
    ];
  collection_task = package: collection: {
    name = "package_store_collection";
    invocation = process.invocation "${package}/bin/nix-collect-garbage" (
      age_arguments collection.age
    );
    time = { inherit (collection.time) hour minute; };
  };
in
adapter {
  port = ports.flavors.package_store;
  name = "nix";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
    ports.flavors.security.authorization
    ports.flavors.services.task_scheduler
  ];
  settings = structure "nix" {
    package = field type.derivation { default = nix; };
    experimental_features = field (type.list type.text) {
      default = [
        "nix-command"
        "flakes"
      ];
    };
    build = field build_settings { default = { }; };
    substitution = field substitution_settings { default = { }; };
    free_space = field free_space_settings { default = { }; };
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
        free_space
        optimisation
        outputs
        package
        registry
        substitution
        ;
      store_build = node.build;
      build_accounts = genList build_account build.account_count;
      automatic_optimisation = boolToString (optimisation == "automation");
      builder_substitution = build.substitution == "remote_builder";
      remote_substitution = boolToString builder_substitution;
      error_continuation = boolToString (build.error == "continuation");
      output_retention = boolToString (outputs == "retention");
      derivation_retention = boolToString (derivations == "retention");
      signature_requirement = boolToString (node.signatures == "requirement");
      sandbox_fallback = boolToString (build.sandbox.fallback == "permission");
      substitution_fallback = boolToString (substitution.fallback == "building");
      jobs_text =
        if store_build.jobs == null then "auto" else toString store_build.jobs;
      machine_lines = map build_machine_line store_build.machines;
      machine_presence = machine_lines != [ ];
      builders_line = "builders = ${concatStringsSep " ; " machine_lines}";
      builders_lines = optional machine_presence builders_line;
      timeout_presence = substitution.timeout != null;
      timeout_seconds = substitution.timeout.milliseconds / 1000;
      timeout_line = "connect-timeout = ${toString timeout_seconds}";
      timeout_lines = optional timeout_presence timeout_line;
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
        "cores = ${toString store_build.cores}"
        (list_line "experimental-features" settings.experimental_features)
        "fallback = ${substitution_fallback}"
        "flake-registry = /etc/nix/registry.json"
        "keep-going = ${error_continuation}"
        "keep-derivations = ${derivation_retention}"
        "keep-outputs = ${output_retention}"
        "max-jobs = ${jobs_text}"
        "require-sigs = ${signature_requirement}"
        "sandbox = ${sandbox_values.${store_build.sandbox}}"
        "sandbox-fallback = ${sandbox_fallback}"
        (list_line "substituters" node.substituters)
        (list_line "trusted-public-keys" node.public_keys)
        (list_line "trusted-users" trusted_users)
      ]
      ++ builders_lines
      ++ timeout_lines
      ++ size_line "min-free" free_space.minimum
      ++ size_line "max-free" free_space.maximum;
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
      collection_presence = node.collection != null;
      task_contribution = contribution ports.flavors.services.task_scheduler {
        tasks = [ (collection_task package node.collection) ];
      };
      task_contributions = optional collection_presence task_contribution;
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [ (daemon_service package) ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [
            package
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
      ]
      ++ task_contributions;
    };
}

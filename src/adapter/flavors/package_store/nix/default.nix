{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep genList toJSON;
  inherit (cymenixos)
    adapter
    error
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
    nix-zsh-completions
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
  substitution_locations = type.enumeration [
    "machine"
    "remote_builder"
  ];
  retention_settings = structure "nix retention" {
    outputs = field type.boolean { default = false; };
    derivations = field type.boolean { default = false; };
  };
  optimisation_settings = structure "nix optimisation" {
    automation = field type.boolean { default = false; };
  };
  sandbox_settings = structure "nix sandbox" {
    fallback = field type.boolean { default = true; };
  };
  build_settings = structure "nix build" {
    account_count = field type.integer { default = 32; };
    continuation = field type.boolean { default = false; };
    substitution = field substitution_locations { default = "machine"; };
    sandbox = field sandbox_settings { default = { }; };
  };
  size = structure "size" {
    bytes = field type.integer { };
  };
  free_space_settings = structure "nix free space" {
    minimum = option_field size;
    maximum = option_field size;
  };
  public_cache = structure "nix public cache" {
    substituters = field (type.list type.text) {
      default = [ "https://cache.nixos.org/" ];
    };
    public_keys = field (type.list type.text) {
      default = [
        "cache.nixos.org-1:6NCHdD59X431o0gWypbMrAURkbJ16ZPMQFGspcDShjY="
      ];
    };
  };
  substitution_settings = structure "nix substitution" {
    public_cache = field public_cache { default = { }; };
    fallback = field type.boolean { default = false; };
    timeout = option_field duration;
  };
  presence = _: value: value != null;
  stated_list = fallback: values: if values == [ ] then fallback else values;
  list_line = name: values: "${name} = ${concatStringsSep " " values}";
  sandbox_values = {
    isolation = "true";
    relaxation = "relaxed";
  };
  sandbox_value =
    sandbox: if sandbox == null then "false" else sandbox_values.${sandbox};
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
  age_errors =
    collection:
    let
      age = if collection == null then null else collection.age;
      milliseconds = if age == null then 0 else age.milliseconds;
      day_remainder = milliseconds - milliseconds / day * day;
      mismatch = error.mismatch.type {
        path = [
          "collection"
          "age"
        ];
        expectation = "an age in whole days, which nix-collect-garbage counts";
        finding = "an age of ${toString milliseconds} milliseconds";
      };
    in
    optional (day_remainder != 0) mismatch;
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
  dependencies.host_name = type.adapter ports.flavors.identity.host_name;
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "root"
    "authorization"
    "tasks"
  ];
  required_realizations = [
    "root"
    "authorization"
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
    retention = field retention_settings { default = { }; };
    optimisation = field optimisation_settings { default = { }; };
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
        free_space
        optimisation
        package
        registry
        substitution
        ;
      store_build = node.build;
      substituters = stated_list substitution.public_cache.substituters node.caches;
      public_keys = stated_list substitution.public_cache.public_keys node.public_keys;
      build_accounts = genList build_account build.account_count;
      automatic_optimisation = boolToString optimisation.automation;
      builder_substitution = build.substitution == "remote_builder";
      remote_substitution = boolToString builder_substitution;
      error_continuation = boolToString build.continuation;
      output_retention = boolToString settings.retention.outputs;
      derivation_retention = boolToString settings.retention.derivations;
      signature_requirement = boolToString node.signatures;
      sandbox_fallback = boolToString build.sandbox.fallback;
      substitution_fallback = boolToString substitution.fallback;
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
        "sandbox = ${sandbox_value store_build.sandbox}"
        "sandbox-fallback = ${sandbox_fallback}"
        (list_line "substituters" substituters)
        (list_line "trusted-public-keys" public_keys)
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
      task_realization = {
        tasks = [ (collection_task package node.collection) ];
      };
      task_realizations = optional collection_presence task_realization;
    in
    {
      errors = age_errors node.collection;
      interface.realization = {
        services = [
          {
            services = [ (daemon_service package) ];
          }
        ];
        root = [
          {
            programs = [
              package
              nix-info
              nix-bash-completions
              nix-zsh-completions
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
          }
        ];
        authorization = [
          {
            inherit realizations;
          }
        ];
        tasks = task_realizations;
      };
    };
}

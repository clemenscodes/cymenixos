{
  core,
  packages,
  sources ? [ ],
}:
let
  inherit (builtins)
    attrValues
    concatMap
    elem
    filter
    head
    listToAttrs
    mapAttrs
    toJSON
    ;
  inherit (packages)
    callPackage
    lib
    linkFarm
    writeText
    ;
  inherit (lib) genAttrs unique;
  inherit (core.generation) manifest_record;
  node_absence = core.module_system.error.absence.node;
  crate_families = import ../../../../crates { inherit callPackage lib; };
  plan_program = crate_families.plan;
  transition_program = crate_families.transition;
  plan_file = import ./plan_file { inherit packages plan_program; };
  platform_packages = packages // import ./packages { inherit packages; };
  structures = import ./structures { inherit core; };
  session_environment = import ./session_environment { inherit core; };
  paths.graphical_session_program = "/usr/libexec/cymenixos/graphical-session-services";
  grub_menu = import ./grub_menu;
  file_system_declarations = import ./file_system_declarations;
  terminal_login = import ./terminal_login;
  capability_wrapper = callPackage ./capability_wrapper {
    inherit transition_program;
  };
  account_home =
    account_name:
    if account_name == "root" then "/root" else "/home/${account_name}";
  state_path = ".local/state/cymenixos";
  profile_path = "${state_path}/profile";
  environment_path = "${state_path}/environment";
  account_path = path: account_name: "${account_home account_name}/${path}";
  account_profile = account_path profile_path;
  account_environment = account_path environment_path;
  generation_link = "/run/cymenixos/generation";
  home_activation =
    account_name: "${generation_link}/homes/${account_name}/activation";
  inherit (core.authority) machine_roots account_roots;
  home = import ./home {
    inherit
      core
      packages
      plan_file
      transition_program
      account_home
      state_path
      profile_path
      environment_path
      session_environment
      ;
  };
  tree = import ../tree { inherit core lib; } {
    sources = [ ../.. ] ++ sources;
    roots = machine_roots ++ account_roots;
    arguments = {
      inherit
        core
        plan_file
        transition_program
        crate_families
        capability_wrapper
        account_home
        account_profile
        account_environment
        environment_path
        home_activation
        ;
      packages = platform_packages;
      platform = {
        inherit
          structures
          session_environment
          paths
          grub_menu
          file_system_declarations
          terminal_login
          ;
        private_directory = path: {
          inherit path;
          mode = "0700";
        };
      };
    };
  };
  assembly_source = ../../../application/machine_assembly;
  machine_assembly = import assembly_source { inherit core; };
  inherit (core.module_system.tree) identifier key_text;
  inherit (tree) ports;
  port_instances =
    outcome: port:
    let
      port_instance_presence = instance: instance.port_key == port.key;
    in
    filter port_instance_presence (attrValues outcome.instances);
  instance_interface =
    outcome: instance: outcome.interfaces.${key_text instance.path};
  flavor_entry_presence =
    flavor: entry: (entry.entry_names.flavor or flavor) == flavor;
  first_interface =
    outcome: instances:
    if instances == [ ] then null else instance_interface outcome (head instances);
  single_interface =
    outcome: port: first_interface outcome (port_instances outcome port);
  flavor_interface =
    outcome: port: flavor:
    let
      flavor_presence = instance: instance.entry_names.flavor == flavor;
      flavor_instances = filter flavor_presence (port_instances outcome port);
    in
    first_interface outcome flavor_instances;
  manifest_document =
    flavor: entries:
    let
      flavor_manifest_entries = filter (flavor_entry_presence flavor) entries;
    in
    map manifest_record flavor_manifest_entries;
  machine_value =
    configuration:
    let
      outcome = machine_assembly { inherit tree configuration; };
      hierarchy_port = ports.flavors.base.hierarchy;
      hierarchies = port_instances outcome hierarchy_port;
      flavor_name = instance: instance.entry_names.flavor;
      flavor_names = unique (map flavor_name hierarchies);
      inherit (configuration.flavors) default_flavor;
      hierarchy = flavor_interface outcome hierarchy_port;
      inherit (outcome) manifest;
      authorization_grants =
        flavor:
        let
          authorization_port = ports.flavors.security.authorization;
          authorization = flavor_interface outcome authorization_port flavor;
        in
        if authorization == null then [ ] else authorization.grants;
      home_entries = _: flavor_home: flavor_home.entries;
      flavor_manifest = flavor: {
        instances = manifest_document flavor manifest;
        grants = authorization_grants flavor;
        homes = mapAttrs home_entries (flavor_homes flavor);
      };
      manifest_text = flavor: toJSON (flavor_manifest flavor);
      manifest_file = flavor: writeText "manifest.json" (manifest_text flavor);
      manifest_entry = flavor: {
        name = "manifest.json";
        path = manifest_file flavor;
      };
      account_binding_presence = binding: elem (head binding.path) account_roots;
      inherit (outcome.configuration_check) bindings;
      account_bindings = filter account_binding_presence bindings;
      flavor_users =
        flavor:
        let
          flavor_binding_presence = binding: binding.entry_names.flavor == flavor;
          binding_user = binding: binding.entry_names.user;
        in
        map binding_user (filter flavor_binding_presence account_bindings);
      preferences_path = ports.preferences.path;
      user_home =
        flavor: user_name:
        let
          home_presence =
            record:
            record.receiver_path == preferences_path
            && (record.entry_names.flavor or null) == flavor
            && (record.entry_names.user or null) == user_name;
          home_records = filter home_presence outcome.contribution_records;
        in
        home {
          inherit user_name;
          contribution_records = home_records;
        };
      flavor_homes = flavor: genAttrs (flavor_users flavor) (user_home flavor);
      home_link = flavor: user_name: {
        name = "homes/${user_name}";
        path = (user_home flavor user_name).generation;
      };
      flavor_entries =
        flavor:
        (hierarchy flavor).entries
        ++ [ (manifest_entry flavor) ]
        ++ map (home_link flavor) (flavor_users flavor);
      flavor_generation =
        flavor:
        let
          farm_entries = flavor_entries flavor;
        in
        linkFarm "flavor-${flavor}" farm_entries;
      flavors_record = writeText "flavors.json" (toJSON {
        inherit default_flavor;
        flavors = flavor_names;
      });
      flavor_link = flavor: {
        name = "flavors/${flavor}";
        path = flavor_generation flavor;
      };
      generation_entries = [
        {
          name = "flavors.json";
          path = flavors_record;
        }
      ]
      ++ map flavor_link flavor_names;
      generation = linkFarm "generation" generation_entries;
      boot_entry = flavor: {
        generation = flavor_generation flavor;
        inherit (hierarchy flavor) kernel initramfs;
        parameters = (hierarchy flavor).parameters ++ [
          "init=${generation}/flavors/${flavor}/activation"
        ];
      };
      flavors = genAttrs flavor_names boot_entry;
      pool_entry = instance: {
        name = instance.entry_names.pool;
        value = instance_interface outcome instance;
      };
      pools = listToAttrs (
        map pool_entry (port_instances outcome ports.system.storage.pools)
      );
      file_system =
        instance:
        instance_interface outcome instance
        // {
          inherit (instance.entry_names) pool partition;
          volume = instance.entry_names.volume or null;
        };
      partition_port = ports.system.storage.pools.partitions;
      file_system_ports = [
        partition_port.filesystem
        partition_port.subpool.volumes.filesystem
      ];
      port_file_systems = port: map file_system (port_instances outcome port);
      file_systems = concatMap port_file_systems file_system_ports;
      default_difference = flavor: flavor != default_flavor;
      remaining_flavors = filter default_difference flavor_names;
      flavors_directory = identifier ports.flavors.path;
      flavor_collection_presence =
        collection: collection.directory == flavors_directory;
      inherit (outcome.configuration_check) collections;
      flavor_collections = filter flavor_collection_presence collections;
      collection_names = collection: collection.names;
      declared_flavors = concatMap collection_names flavor_collections;
      hierarchy_absence = flavor: !(elem flavor flavor_names);
      bare_flavors = filter hierarchy_absence declared_flavors;
      hierarchy_error =
        flavor:
        node_absence {
          path = [
            "flavors"
            flavor
            "base"
            "hierarchy"
          ];
          inherit (hierarchy_port) key;
        };
      hierarchy_errors = map hierarchy_error bare_flavors;
      home_errors =
        let
          flavor_errors =
            flavor:
            let
              user_errors = user_name: (user_home flavor user_name).errors;
            in
            concatMap user_errors (flavor_users flavor);
        in
        concatMap flavor_errors flavor_names;
    in
    if outcome.errors != [ ] then
      { inherit (outcome) errors; }
    else if hierarchy_errors != [ ] then
      { errors = hierarchy_errors; }
    else if home_errors != [ ] then
      { errors = home_errors; }
    else
      {
        errors = [ ];
        inherit
          outcome
          generation
          default_flavor
          flavors
          pools
          file_systems
          ;
        flavor_order = [ default_flavor ] ++ remaining_flavors;
        homes = genAttrs flavor_names flavor_homes;
        manifests = genAttrs flavor_names flavor_manifest;
        bootloader = single_interface outcome ports.system.startup.bootloader;
      };
in
{
  inherit
    tree
    plan_program
    transition_program
    account_home
    account_profile
    account_environment
    home_activation
    home
    structures
    session_environment
    paths
    grub_menu
    file_system_declarations
    terminal_login
    ;
  machine = machine_value;
  extension =
    consumer_sources:
    import ./. {
      inherit core packages;
      sources = sources ++ consumer_sources;
    };
}

{
  core,
  nixpkgs,
  editor ? null,
  flake,
  sources ? [ ],
}:
let
  inherit (builtins)
    attrNames
    concatStringsSep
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
    closureInfo
    lib
    linkFarm
    writeText
    ;
  inherit (lib) genAttrs unique;
  inherit (core.generation) manifest_record;
  node_absence = core.module_system.error.absence.node;
  crate_families = import ../../../../crates { inherit callPackage lib; };
  disk_image = callPackage ./disk_image { };
  memory_stick = callPackage ./memory_stick { };
  memory_start = import ./memory_start { inherit packages; };
  memory_status = import ./memory_machine/status {
    inherit packages;
    inherit (core) process;
  };
  emulation = callPackage ./emulation { inherit core disk_image; };
  package_fixes = _: previous: import ./packages { packages = previous; };
  card_pinentry = import ./card_pinentry { packages = systemd_free_packages; };
  command_wrapper = import ./command_wrapper {
    packages = systemd_free_packages;
    inherit card_pinentry;
  };
  systemd_free_packages = nixpkgs.appendOverlays [ package_fixes ];
  editor_build =
    editor:
    let
      editor_packages = "${editor.source}/nix/flake/packages";
      syntax = systemd_free_packages.callPackage "${editor_packages}/syntax" { };
      build = systemd_free_packages.callPackage "${editor_packages}/default" {
        inherit (editor) source;
        inherit syntax;
      };
    in
    build // { inherit (editor) source; };
  editor_packages =
    if editor != null then { cymenixvim = editor_build editor; } else { };
  packages =
    systemd_free_packages
    // {
      linux-pam = systemd_free_packages.login_pam;
      cymenixos = crate_families.transition;
      cymenixos_command = command_wrapper crate_families.transition;
      inherit card_pinentry;
    }
    // editor_packages;
  plan_file = import ./plan_file { inherit packages; };
  printable_value = import ./printable_value;
  reference_page = import ./reference_page { inherit packages; };
  structures = import ./structures { inherit core; };
  session_environment = import ./session_environment { inherit core; };
  paths = {
    graphical_session_program = "/usr/libexec/cymenixos/graphical-session-services";
    runtime_directory = "/run/user";
    home_environment = "${state_path}/home/environment";
    home_services = "${state_path}/home/services";
    font_cache = "/usr/lib/fontconfig/cache";
  };
  boot_menu = import ./boot_menu;
  early_archive = import ./early_archive;
  firmware_attempt = import ./firmware_attempt;
  grub_menu = import ./grub_menu {
    inherit boot_menu early_archive firmware_attempt;
  };
  grub_core_image = ./grub_core_image;
  grub_installation = import ./grub_installation;
  image_writer = import ./image_writer { inherit boot_menu; };
  pool_layout = import ./pool_layout;
  signature_probe = import ./signature_probe;
  zfs_presence = import ./zfs_presence { };
  share_layers = import ./share_layers;
  creation_guard = import ./creation_guard;
  file_system_declarations = import ./file_system_declarations;
  volume_growth = import ./volume_growth;
  terminal_login = import ./terminal_login;
  rescue_shell = import ./rescue_shell { inherit packages; };
  card_key = import ./card_key { inherit (packages) lib; };
  network_wake = import ./network_wake {
    inherit packages;
    inherit (core) process;
  };
  kernel_configuration = import ./kernel_configuration {
    inherit packages;
    inherit (core) process;
  };
  font_configuration = import ./font_configuration;
  applications = import ./applications;
  checkout = import ./checkout { inherit core; };
  capability_wrapper = callPackage ./capability_wrapper {
    inherit (packages) cymenixos;
  };
  bus_name_readiness = callPackage ./bus_name_readiness { inherit core; };
  i686_layout = drivers: callPackage ./i686_layout { inherit drivers; };
  account_home =
    account_name:
    if account_name == "root" then "/root" else "/home/${account_name}";
  state_path = ".local/state/cymenixos";
  profile_path = "${state_path}/profile";
  account_path = path: account_name: "${account_home account_name}/${path}";
  account_profile = account_path profile_path;
  generation_link = "/run/cymenixos/generation";
  machine_home = account_name: "${generation_link}/homes/${account_name}";
  inherit (core.authority) machine_roots account_roots;
  home = import ./home {
    inherit packages;
    inherit
      core
      plan_file
      account_home
      state_path
      profile_path
      session_environment
      ;
  };
  linux = {
    inherit
      structures
      session_environment
      paths
      firmware_attempt
      grub_menu
      grub_core_image
      grub_installation
      early_archive
      boot_menu
      image_writer
      pool_layout
      signature_probe
      zfs_presence
      share_layers
      creation_guard
      file_system_declarations
      volume_growth
      terminal_login
      rescue_shell
      card_key
      network_wake
      kernel_configuration
      font_configuration
      applications
      bus_name_readiness
      checkout
      i686_layout
      ;
    private_directory = path: {
      inherit path;
      mode = "0700";
    };
  };
  module_system_members = removeAttrs core.module_system [
    "error"
    "tree"
    "configuration"
  ];
  configuration_constructors = import ./configuration_constructors {
    inherit tree;
    inherit (core) error;
  };
  cymenixos =
    core
    // module_system_members
    // {
      inherit
        ports
        tree
        linux
        plan_file
        crate_families
        capability_wrapper
        account_home
        account_profile
        machine_home
        ;
      inherit packages;
    };
  tree = import ../tree { inherit core lib; } {
    sources = [ ../.. ] ++ sources;
    roots = machine_roots ++ account_roots;
    arguments = {
      inherit cymenixos;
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
  platform_extension =
    consumer_sources:
    import ./. {
      inherit
        core
        nixpkgs
        editor
        flake
        ;
      sources = sources ++ consumer_sources;
    };
  resolution_text =
    errors: concatStringsSep "\n" (map core.error.description errors);
  configuration =
    { directory, self }:
    let
      inherit (packages.stdenv.hostPlatform) system;
      file_argument = flake // {
        lib = flake.lib // {
          ${system} = library;
        };
      };
      file_arguments = {
        cymenixos = file_argument;
        inherit system self;
      };
      result = configuration_constructors.resolution file_arguments directory;
    in
    if result.errors == [ ] then
      result.configuration
    else
      throw (resolution_text result.errors);
  load =
    {
      directory,
      self,
      extensions ? [ ],
    }:
    let
      location = { inherit directory self; };
    in
    if extensions == [ ] then
      machine_value (configuration location)
    else
      (platform_extension extensions).load location;
  machine_failure =
    errors:
    let
      failure = throw (concatStringsSep "\n" (map core.error.description errors));
    in
    {
      inherit errors;
      outcome = failure;
      reference = failure;
      generation = failure;
      default_flavor = failure;
      flavors = failure;
      pools = failure;
      file_systems = failure;
      flavor_order = failure;
      homes = failure;
      manifests = failure;
      bootloader = failure;
    };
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
          account_services_port = ports.flavors.session.account_services;
          account_services = flavor_interface outcome account_services_port flavor;
          service_directories =
            if account_services == null then { } else account_services.service_directories;
        in
        home {
          inherit user_name;
          contribution_records = home_records;
          service_directory = service_directories.${user_name} or null;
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
      reference = printable_value (
        core.module_system.reference.machine {
          inherit tree;
          inherit (outcome.configuration_check) instances;
        }
      );
      reference_record = writeText "reference.json" (toJSON reference);
      flavors_record = writeText "flavors.json" (toJSON {
        inherit default_flavor;
        flavors = flavor_names;
      });
      flavor_link = flavor: {
        name = "flavors/${flavor}";
        path = flavor_generation flavor;
      };
      disks_instances = port_instances outcome ports.system.storage.disks;
      storage_document =
        instance: (instance_interface outcome instance).storage or null;
      storage_documents = filter (document: document != null) (
        map storage_document disks_instances
      );
      storage_entry = document: {
        name = "storage.json";
        path = document;
      };
      generation_entries = [
        {
          name = "flavors.json";
          path = flavors_record;
        }
        {
          name = "reference.json";
          path = reference_record;
        }
        {
          name = "reference.html";
          path = reference_page reference;
        }
        {
          name = "cymenixos";
          path = packages.cymenixos_command;
        }
      ]
      ++ map storage_entry storage_documents
      ++ map flavor_link flavor_names;
      store_generation = linkFarm "generation" generation_entries;
      endpoint = configuration.system.storage.unlocking.endpoint or { };
      memory_settings = {
        processor = configuration.system.hardware.processor.adapter;
        authorized_keys = endpoint.authorized_keys or [ ];
        terminals = [ "tty1" ];
        network_interfaces = configuration.system.hardware.network_interfaces or { };
      };
      memory_machine = machine_value (
        import ./memory_machine (memory_settings // { status = memory_status; })
      );
      memory_archive = disk_image.image memory_machine;
      bootloader_interface = single_interface outcome ports.system.startup.bootloader;
      system_code = bootloader_interface.installation.efi_system or null;
      memory_start_program = memory_start {
        signature = bootloader_interface.efi_signature or null;
        system_directory =
          if system_code == null then null else system_code.mount_point;
        boot_directory = bootloader_interface.files.mount_point;
      };
      memory_start_file = writeText "memory-start" "${memory_start_program}/bin/memory-start";
      memory_image = linkFarm "memory-image" [
        {
          name = "memory.tar";
          path = "${memory_archive}/memory.tar";
        }
        {
          name = "generation";
          path = "${memory_archive}/generation";
        }
        {
          name = "start";
          path = memory_start_file;
        }
        {
          name = "start-closure";
          path = closureInfo { rootPaths = [ memory_start_program ]; };
        }
      ];
      generation = store_generation // {
        closure = closureInfo { rootPaths = [ store_generation ]; };
        inherit memory_image;
        memory_stick = memory_stick memory_image;
      };
      boot_entry = flavor: {
        generation = flavor_generation flavor;
        inherit (hierarchy flavor) kernel initramfs;
        parameters = (hierarchy flavor).parameters ++ [
          (boot_menu.activation_parameter generation flavor)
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
      machine_failure outcome.errors
    else if hierarchy_errors != [ ] then
      machine_failure hierarchy_errors
    else if home_errors != [ ] then
      machine_failure home_errors
    else
      {
        errors = [ ];
        inherit
          outcome
          reference
          generation
          default_flavor
          flavors
          pools
          file_systems
          ;
        flavor_order = boot_menu.flavor_order {
          inherit flavor_names default_flavor;
        };
        homes = genAttrs flavor_names flavor_homes;
        manifests = genAttrs flavor_names flavor_manifest;
        bootloader = single_interface outcome ports.system.startup.bootloader;
      };
  account_value =
    { machine, configuration }:
    let
      configuration_errors = core.authority.configuration_errors configuration;
      inherit (configuration.authority) account_name;
      entry = configuration.preferences.${account_name} or { };
      machine_preferences = machine.preferences or { };
      preferences = machine_preferences // {
        ${account_name} = entry;
      };
      account_machine = machine_value (machine // { inherit preferences; });
      flavor_names = attrNames account_machine.homes;
      flavor_home =
        flavor: account_machine.homes.${flavor}.${account_name}.generation;
    in
    if configuration_errors != [ ] then
      { errors = configuration_errors; }
    else if account_machine.errors != [ ] then
      { inherit (account_machine) errors; }
    else
      {
        errors = [ ];
        homes = genAttrs flavor_names flavor_home;
      };
  machine_reference =
    { directory, self }:
    reference_page
      (machine_value (configuration {
        inherit directory self;
      })).reference;
  offer_page = reference_page (
    printable_value (core.module_system.reference.offer tree)
  );
  platform = {
    inherit
      tree
      offer_page
      reference_page
      account_home
      account_profile
      machine_home
      home
      structures
      session_environment
      paths
      grub_menu
      boot_menu
      image_writer
      file_system_declarations
      terminal_login
      font_configuration
      applications
      ;
    inherit cymenixos configuration load;
    machine = machine_value;
    reference = machine_reference;
    memory_machine =
      settings:
      machine_value (
        import ./memory_machine (settings // { status = memory_status; })
      );
    inherit emulation;
    disk_image = disk_image.image;
    inherit memory_stick;
    account = account_value;
    inherit packages;
    extension = platform_extension;
  };
  library = removeAttrs platform [ "packages" ] // {
    inherit core;
    inherit (configuration_constructors) ports;
  };
in
platform
// {
  inherit library;
}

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
    concatLists
    concatMap
    filter
    head
    ;
  inherit (packages)
    callPackage
    closureInfo
    lib
    linkFarm
    writeText
    ;
  inherit (lib) filterAttrs genAttrs unique;
  realization_offers = import ../realization_offers { inherit core; };
  crate_families = import ../../../../../../crates { inherit callPackage lib; };
  disk_image = callPackage ../disk_image { };
  memory_stick = callPackage ../memory/stick { };
  memory_start = import ../memory/start { inherit packages; };
  memory_status = import ../memory/machine/status {
    inherit packages;
    inherit (core) process;
  };
  emulation = callPackage ../emulation {
    inherit core disk_image;
    cymenixos_program = crate_families.transition;
    inherit machine_value realization_offers paths;
    inherit (structures) channels;
  };
  package_fixes = _: previous: import ../packages { packages = previous; };
  command_wrapper = import ../command/wrapper { inherit packages; };
  command_assembly =
    arguments:
    command_wrapper ({ program = crate_families.transition; } // arguments);
  command_composition = import ../command/composition {
    inherit lib command_assembly field_values;
  };
  command_machine = configuration {
    directory = ../command/machine;
    self = null;
  };
  memory_machine = import ../memory/machine/machine_configuration {
    inherit configuration;
    status = memory_status;
  };
  editor_build =
    editor:
    let
      editor_packages = "${editor.source}/nix/flake/packages";
      syntax = packages.callPackage "${editor_packages}/syntax" { };
      build = packages.callPackage "${editor_packages}/default" {
        inherit (editor) source;
        inherit syntax;
      };
    in
    build // { inherit (editor) source; };
  editor_packages =
    if editor != null then { cymenixvim = editor_build editor; } else { };
  packages =
    nixpkgs.appendOverlays [ package_fixes ]
    // {
      linux-pam = packages.login_pam;
      cymenixos = crate_families.transition;
      cymenixos_command = (machine_value command_machine).command;
    }
    // editor_packages;
  invocation_program = import ../invocation_program {
    inherit packages;
    inherit (core) process;
  };
  printable_value = import ../printable_value;
  reference_page = import ../reference_page { inherit packages; };
  structures = import ../structures { inherit core; };
  session_environment = import ../session_environment { inherit core; };
  paths = {
    graphical_session_program = "/usr/libexec/cymenixos/graphical-session-services";
    runtime_directory = "/run/user";
    home_environment = "${state_path}/home/environment";
    home_services = "${state_path}/home/services";
    secrets = {
      directory = "/run/secrets";
      account_directory = "home";
    };
  };
  boot_menu = import ../boot_menu;
  early_archive = import ../early/archive;
  firmware_attempt = import ../firmware_attempt;
  load_option = import ../load_option { inherit packages; };
  signature_probe = import ../signature_probe;
  share_layers = import ../share_layers;
  layer_handoff = import ../layer_handoff;
  creation_guard = import ../creation_guard;
  volume_growth = import ../volume_growth;
  place_devices = import ../place_devices { inherit core; };
  field_values = import ../field_values;
  offer_values = import ../offer_values;
  account_homes = import ../account_homes;
  rescue_shell = import ../rescue_shell { inherit packages; };
  root_composition = import ../root_composition { inherit cymenixos; };
  early_program = import ../early/program {
    inherit (packages) binutils stdenvNoCC;
  };
  kernel_configuration = import ../kernel_configuration {
    inherit packages field_values;
    inherit (core) process;
  };
  applications = import ../applications;
  checkout = import ../checkout { inherit core; };
  capability_wrapper = callPackage ../capability_wrapper {
    inherit (packages) cymenixos;
  };
  i686_layout = drivers: callPackage ../i686_layout { inherit drivers; };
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
  home = import ../home {
    inherit packages;
    inherit
      core
      invocation_program
      account_home
      state_path
      profile_path
      session_environment
      field_values
      offer_values
      ;
  };
  linux = {
    inherit
      structures
      session_environment
      paths
      firmware_attempt
      load_option
      early_archive
      boot_menu
      signature_probe
      share_layers
      layer_handoff
      creation_guard
      volume_growth
      place_devices
      field_values
      offer_values
      account_homes
      rescue_shell
      early_program
      command_assembly
      command_composition
      kernel_configuration
      applications
      checkout
      i686_layout
      invocation_program
      root_composition
      home
      printable_value
      reference_page
      ;
    probe = callPackage ../probe { inherit core; };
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
  configuration_constructors = import ../configuration_constructors {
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
        crate_families
        capability_wrapper
        account_home
        account_profile
        machine_home
        ;
      inherit packages;
    };
  tree = core.module_system.tree.walk {
    sources = [ ../../../.. ] ++ sources;
    roots = machine_roots ++ account_roots;
    arguments = {
      inherit cymenixos;
    };
  };
  assembly_source = ../../../../../application/assembly/machine;
  machine_assembly = import assembly_source { inherit core; };
  inherit (core.module_system.tree) key_text;
  inherit (tree) ports;
  port_instances =
    outcome: port:
    let
      port_instance_presence = instance: instance.port_key == port.key;
    in
    filter port_instance_presence (attrValues outcome.instances);
  instance_interface =
    outcome: instance: outcome.interfaces.${key_text instance.path};
  first_interface =
    outcome: instances:
    if instances == [ ] then null else instance_interface outcome (head instances);
  flavor_interface =
    outcome: port: flavor:
    let
      flavor_presence = instance: instance.entry_names.flavor == flavor;
      flavor_instances = filter flavor_presence (port_instances outcome port);
    in
    first_interface outcome flavor_instances;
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
  machine_error =
    errors:
    let
      evaluation_error = throw (
        concatStringsSep "\n" (map core.error.description errors)
      );
    in
    {
      inherit errors;
      outcome = evaluation_error;
      reference = evaluation_error;
      generation = evaluation_error;
      default_flavor = evaluation_error;
      flavors = evaluation_error;
      flavor_order = evaluation_error;
      homes = evaluation_error;
      manifests = evaluation_error;
      bootloader = evaluation_error;
      command = evaluation_error;
    };
  machine_value =
    configuration:
    let
      outcome = machine_assembly {
        inherit tree configuration;
        channel_structures = structures.channels;
      };
      platform_instances = port_instances outcome ports.system.platform;
      platform_errors =
        if platform_instances == [ ] then
          [
            (core.error.absence.node {
              path = [
                "system"
                "platform"
              ];
              key = "system.platform";
            })
          ]
        else
          [ ];
      selected_platform = first_interface outcome platform_instances;
      inherit (selected_platform) default_flavor bootloader;
      flavor_names = attrNames selected_platform.flavors;
      reference = printable_value (
        core.module_system.reference.machine {
          inherit tree;
          inherit (outcome.configuration_check) instances;
        }
      );
      store_generation = selected_platform.generation;
      endpoint = configuration.system.storage.unlocking.endpoint or { };
      endpoint_presence = (endpoint.adapter or null) != null;
      endpoint_account = endpoint.account or null;
      shell_keys =
        flavor:
        (configuration.flavors.${flavor}.network.remote.shell or { }).authorized_keys
          or { };
      endpoint_keys =
        flavor:
        if !endpoint_presence then
          [ ]
        else if endpoint_account == null then
          concatLists (attrValues (shell_keys flavor))
        else
          (shell_keys flavor).${endpoint_account} or [ ];
      memory_keys = flavor: endpoint_keys flavor ++ (shell_keys flavor).root or [ ];
      default_configuration = configuration.flavors.${default_flavor} or { };
      default_discovery =
        (default_configuration.network or { }).names.discovery or { };
      declared_ethernet =
        ((default_configuration.network or { }).connection or { }).ethernet or { };
      memory_ethernet = declared_ethernet // {
        networks = filterAttrs (_: core.network.fixed_address_presence) (
          declared_ethernet.networks or { }
        );
      };
      memory_settings = {
        processor = configuration.system.hardware.processor or null;
        host_name = (default_configuration.identity or { }).host_name.name or null;
        discovery_domain = (default_discovery.domains or { }).name or "local";
        authorized_keys = unique (concatMap memory_keys flavor_names);
        terminals = [ "tty1" ];
        network_interfaces = configuration.system.hardware.network_interfaces or { };
        ethernet = memory_ethernet;
      };
      memory_configuration = memory_machine memory_settings;
      memory_console = memory_configuration.flavors.console;
      memory_host_name = writeText "host-name" (
        memory_console.identity.host_name.name
        + "."
        + memory_console.network.names.discovery.domains.name
      );
      memory_shell = memory_console.network.remote.shell;
      memory_host_key_path = writeText "host-key-path" memory_shell.host_key.file;
      memory_archive = disk_image.image (machine_value memory_configuration);
      system_code = bootloader.installation.efi_system or null;
      init_interface =
        flavor_interface outcome ports.flavors.startup.init
          default_flavor;
      memory_start_program = memory_start {
        signature = bootloader.efi_signature or null;
        system_directory =
          if system_code == null then null else system_code.mount_point;
        boot_directory = bootloader.files.mount_point;
        kernel_restart_probe = init_interface.kernel_restart_probe or null;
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
          name = "host-name";
          path = memory_host_name;
        }
        {
          name = "host-key-path";
          path = memory_host_key_path;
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
    in
    if outcome.errors != [ ] then
      machine_error outcome.errors
    else if platform_errors != [ ] then
      machine_error platform_errors
    else
      {
        errors = [ ];
        inherit
          outcome
          reference
          generation
          default_flavor
          bootloader
          ;
        inherit (selected_platform)
          flavors
          flavor_order
          homes
          manifests
          command
          ;
      };
  account_error = errors: {
    inherit errors;
    inherit (machine_error errors) homes;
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
      account_error configuration_errors
    else if account_machine.errors != [ ] then
      account_error account_machine.errors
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
      boot_menu
      applications
      realization_offers
      ;
    inherit cymenixos configuration load;
    machine = machine_value;
    reference = machine_reference;
    memory_machine = settings: machine_value (memory_machine settings);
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

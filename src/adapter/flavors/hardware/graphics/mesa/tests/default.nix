{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    derivation
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/graphics";
  inherit (node.adapters) mesa;
  driver = derivation {
    name = "driver-1.0";
    system = "x86_64-linux";
    builder = "/bin/sh";
  };
  outcome =
    value:
    mesa.implementation {
      node = { };
      settings = filling {
        type = mesa.settings;
        inherit value;
      };
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  realization = value: (outcome value).interface.realization;
  root_work = value: head (realization value).root;
  offered_channels =
    value:
    let
      offered_presence = channel: (realization value).${channel} != [ ];
    in
    filter offered_presence (attrNames (realization value));
  store_parts =
    path: match "/nix/store/[a-z0-9]+-(.*)-[0-9][^/-]*(/.*)?" "${path}";
  package_name = path: head (store_parts path);
  variable_value =
    value: name:
    let
      variables = (root_work value).session_variables;
      named = filter (variable: variable.name == name) variables;
    in
    (head named).value;
  library_pattern = packages: "/nix/store/[a-z0-9]+-${packages}/lib";
  mesa_library = library_pattern "mesa-[^/]+";
  driver_library = library_pattern "driver-[^/]+";
  libraries_pattern = "${mesa_library}:${driver_library}";
  i686_libraries = variable_value i686_value "LD_LIBRARY_PATH";
  i686_value = {
    i686.drivers = [ driver ];
  };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = mesa.settings;
        inherit value;
      }
    );
in
[
  {
    name = "mesa without a kernel driver offers its realization in the channel root alone";
    outcome = offered_channels { };
    expectation = [ "root" ];
  }
  {
    name =
      "the kernel driver of the graphics starts in the initramfs, so the console of the start"
      + " shows the prompts of the unlocking where no firmware hands over its picture";
    outcome =
      let
        driver_value = {
          kernel_driver = "amdgpu";
        };
        initramfs = head (realization driver_value).early;
      in
      {
        channels = offered_channels driver_value;
        modules = initramfs.modules.start;
      };
    expectation = {
      channels = [
        "early"
        "root"
      ];
      modules = [ "amdgpu" ];
    };
  }
  {
    name =
      "mesa offers the variables it gives every session, the presence of Vulkan"
      + " and no command of the load";
    outcome =
      let
        inherit (outcome { }) interface;
      in
      {
        variables = interface.session_variables == (root_work { }).session_variables;
        inherit (interface) vulkan;
        commands = interface ? commands;
      };
    expectation = {
      variables = true;
      vulkan = true;
      commands = false;
    };
  }
  {
    name = "the root installs the package mesa by default";
    outcome = map package_name (root_work { }).programs;
    expectation = [ "mesa" ];
  }
  {
    name = "a driver that a configuration adds follows the package mesa";
    outcome = map package_name (root_work { drivers = [ driver ]; }).programs;
    expectation = [
      "mesa"
      "driver"
    ];
  }
  {
    name = "the libraries of the drivers join in the path of the libraries";
    outcome =
      match libraries_pattern (
        variable_value { drivers = [ driver ]; } "LD_LIBRARY_PATH"
      ) != null;
    expectation = true;
  }
  {
    name = "a machine without drivers of 32 bits states no layout of 32 bits";
    outcome = {
      programs = map package_name (root_work { }).programs;
      backends = variable_value { } "GBM_BACKENDS_PATH";
    };
    expectation = {
      programs = [ "mesa" ];
      backends = "/usr/lib/gbm";
    };
  }
  {
    name =
      "drivers of 32 bits are one layout of the root at /usr/lib32 and"
      + " /usr/share, never a link and never a file below /etc";
    outcome = {
      programs = map (program: program.name) (root_work i686_value).programs;
      links = (root_work i686_value).links or [ ];
      configuration_files = (root_work i686_value).configuration_files or [ ];
    };
    expectation = {
      programs = [
        (head (root_work { }).programs).name
        "i686-drivers"
      ];
      links = [ ];
      configuration_files = [ ];
    };
  }
  {
    name = "drivers of 32 bits add their backends and libraries to the paths";
    outcome = {
      backends = variable_value i686_value "GBM_BACKENDS_PATH";
      libraries = match libraries_pattern i686_libraries != null;
    };
    expectation = {
      backends = "/usr/lib/gbm:/usr/lib32/gbm";
      libraries = true;
    };
  }
  {
    name = "a driver that is a text is refused";
    outcome = setting_variants { drivers = [ "mesa" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a driver of 32 bits that is a number is refused";
    outcome = setting_variants { i686.drivers = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that mesa does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]

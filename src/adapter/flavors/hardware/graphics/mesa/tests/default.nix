{ cymenixos, ... }:
let
  inherit (builtins)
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
      contributions = [ ];
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  hierarchy = value: (head (outcome value).contributions).value;
  store_parts =
    path: match "/nix/store/[a-z0-9]+-(.*)-[0-9][^/-]*(/.*)?" "${path}";
  package_name = path: head (store_parts path);
  variable_value =
    value: name:
    let
      variables = (hierarchy value).session_variables;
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
    name = "mesa without a kernel driver contributes to the hierarchy alone";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome { }).contributions;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name =
      "the kernel driver of the graphics starts in the initramfs, so the console of the start"
      + " shows the prompts of the unlocking where no firmware hands over its picture";
    outcome =
      let
        inherit (outcome { kernel_driver = "amdgpu"; }) contributions;
        initramfs = builtins.elemAt contributions 1;
      in
      {
        receivers = map (contribution: contribution.receiver.key) contributions;
        modules = initramfs.value.modules.start;
      };
    expectation = {
      receivers = [
        "flavors.(flavor).base.hierarchy"
        "flavors.(flavor).startup.initramfs"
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
        variables = interface.session_variables == (hierarchy { }).session_variables;
        inherit (interface) vulkan;
        commands = interface ? commands;
      };
    expectation = {
      variables = true;
      vulkan = "presence";
      commands = false;
    };
  }
  {
    name = "the hierarchy installs the package mesa by default";
    outcome = map package_name (hierarchy { }).programs;
    expectation = [ "mesa" ];
  }
  {
    name = "a driver that a configuration adds follows the package mesa";
    outcome = map package_name (hierarchy { drivers = [ driver ]; }).programs;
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
      programs = map package_name (hierarchy { }).programs;
      backends = variable_value { } "GBM_BACKENDS_PATH";
    };
    expectation = {
      programs = [ "mesa" ];
      backends = "/usr/lib/gbm";
    };
  }
  {
    name =
      "drivers of 32 bits are one layout of the hierarchy at /usr/lib32 and"
      + " /usr/share, never a link and never a file below /etc";
    outcome = {
      programs = map (program: program.name) (hierarchy i686_value).programs;
      links = (hierarchy i686_value).links or [ ];
      configuration_files = (hierarchy i686_value).configuration_files or [ ];
    };
    expectation = {
      programs = [
        (head (hierarchy { }).programs).name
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

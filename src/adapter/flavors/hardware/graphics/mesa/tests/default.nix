{
  core,
  platform,
}:
let
  inherit (builtins)
    derivation
    filter
    head
    match
    ;
  inherit (core.module_system) filling type;
  node = platform.tree.nodes."flavors/hardware/graphics";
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
  target_pattern = "/nix/store/[a-z0-9]+-graphics-drivers-i686/lib";
  i686_libraries = variable_value i686_value "LD_LIBRARY_PATH";
  targets_environment = link: match target_pattern link.target != null;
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
    name = "mesa contributes to the hierarchy alone";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome { }).contributions;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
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
    name = "a machine without drivers of 32 bits states no link and no file";
    outcome = {
      inherit (hierarchy { }) links configuration_files;
      backends = variable_value { } "GBM_BACKENDS_PATH";
    };
    expectation = {
      links = [ ];
      configuration_files = [ ];
      backends = "/usr/lib/gbm";
    };
  }
  {
    name = "drivers of 32 bits link /usr/lib32 to their libraries";
    outcome = map (link: link.path) (hierarchy i686_value).links;
    expectation = [ "/usr/lib32" ];
  }
  {
    name = "the link of 32 bits targets the libraries of an environment";
    outcome = map targets_environment (hierarchy i686_value).links;
    expectation = [ true ];
  }
  {
    name = "drivers of 32 bits state the vendors of EGL and icons of Vulkan";
    outcome = map (file: file.path) (hierarchy i686_value).configuration_files;
    expectation = [
      "/etc/glvnd/egl_vendor.d"
      "/etc/xdg/vulkan/icd.d"
    ];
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

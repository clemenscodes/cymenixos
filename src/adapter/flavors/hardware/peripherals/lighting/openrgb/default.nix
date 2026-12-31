{ cymenixos, ... }:
let
  inherit (builtins)
    attrValues
    concatStringsSep
    mapAttrs
    readFile
    substring
    toJSON
    ;
  inherit (cymenixos.packages)
    callPackage
    coreutils
    lib
    procps
    util-linux
    writeShellApplication
    writeText
    writeTextDir
    ;
  inherit (lib)
    concatMapStrings
    genAttrs
    optional
    ;
  inherit (cymenixos)
    adapter
    crate_families
    permission
    ports
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (cymenixos.process) invocation;
  inherit (cymenixos.linux) invocation_program;
  allowlisted_openrgb = callPackage ./package { };
  service_account = "openrgb";
  state_directory = "/var/lib/OpenRGB";
  configuration_path = "/etc/lighting/configuration.json";
  schedule_state_directory = "/var/lib/lighting";
  server_host = "127.0.0.1";
  device_label = "openrgb universal serial bus device";
  universal_serial_bus_device = structure device_label {
    vendor = field type.text { };
    product = field type.text { };
  };
  buses = structure "openrgb buses" {
    peripheral_component_interconnect_devices = list_field type.text;
    adapter_names = list_field type.text;
  };
  access = structure "openrgb access" {
    universal_serial_bus_devices = list_field universal_serial_bus_device;
    inter_integrated_circuit_buses = field buses { default = { }; };
  };
  virtual_machines = structure "openrgb virtual machines" {
    devices = list_field type.text;
  };
  pause_program = writeShellApplication {
    name = "lighting-pause";
    runtimeInputs = [
      coreutils
      procps
    ];
    text = readFile ./pause.sh;
  };
  pause_path = "${pause_program}/bin/lighting-pause";
  pause_retry = {
    interval.milliseconds = 1000;
    time_bound.milliseconds = 60000;
  };
  pause_wait = invocation pause_path [ "absence" ] // {
    retry = pause_retry;
  };
  server = structure "openrgb server" {
    port = field type.integer { default = 6742; };
  };
  server_address = structure "openrgb server address" {
    host = field type.text { };
    port = field type.integer { };
  };
  owner_assignments = [
    ''OWNER="${service_account}"''
    ''MODE="0660"''
  ];
  rule_line =
    matches: concatStringsSep ", " (matches ++ owner_assignments) + "\n";
  device_rules =
    device:
    let
      inherit (device) vendor product;
      hidraw_line = rule_line [
        ''SUBSYSTEM=="hidraw"''
        ''ATTRS{idVendor}=="${vendor}"''
        ''ATTRS{idProduct}=="${product}"''
      ];
      bus_line = rule_line [
        ''SUBSYSTEM=="usb"''
        ''ATTR{idVendor}=="${vendor}"''
        ''ATTR{idProduct}=="${product}"''
      ];
    in
    hidraw_line + bus_line;
  device_bus_rule =
    address:
    rule_line [
      ''SUBSYSTEM=="i2c-dev"''
      ''KERNELS=="${address}"''
    ];
  named_bus_rule =
    name:
    rule_line [
      ''SUBSYSTEM=="i2c-dev"''
      ''ATTR{name}=="${name}"''
    ];
  install_program = "${coreutils}/bin/install";
  setpriv_program = "${util-linux}/bin/setpriv";
  state_arguments = [
    "--directory"
    "--owner=${service_account}"
    "--group=${service_account}"
    "--mode=0750"
    state_directory
  ];
  state_invocation = invocation install_program state_arguments;
  look_document =
    color: look:
    let
      theme_colors = [ (substring 1 6 color) ];
      blank_presence = look != null && look.colors == [ ];
    in
    if color != null && blank_presence then
      look // { colors = theme_colors; }
    else
      look;
  device_document = look_colors: device: {
    inherit (device) controller;
    looks = mapAttrs (name: look_document look_colors.${name}) device.looks;
    zones = attrValues device.zones;
  };
  blank_look_colors = {
    illumination = null;
    darkness = null;
  };
  palette_look_colors = palette: {
    illumination = palette.accent;
    darkness = palette.shadow;
  };
  serial_need = permission.need {
    principal = permission.principal.service_account service_account;
    resource = permission.resources.lighting_controller;
    actions = [ "use" ];
    mechanisms = [ "device_rule" ];
  };
  bus_need = permission.need {
    principal = permission.principal.service_account service_account;
    resource = permission.resources.inter_integrated_circuit_bus;
    actions = [ "use" ];
    mechanisms = [
      "device_rule"
      "kernel_module"
    ];
  };
in
adapter {
  port = ports.flavors.hardware.peripherals.lighting;
  name = "openrgb";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "devices"
    "drivers"
    "hypervisor"
    "tasks"
    "authorization"
    "probes"
    "root"
  ];
  required_realizations = [
    "authorization"
    "root"
  ];
  dependencies.theme = type.option (type.adapter ports.flavors.appearance.theme);
  settings = structure "openrgb" {
    appearance = field cymenixos.appearance.structures.exception {
      default = { };
    };
    package = field type.derivation { default = allowlisted_openrgb; };
    server = field server { default = { }; };
    detectors = list_field type.text;
    access = field access { default = { }; };
    additional_servers = list_field server_address;
    virtual_machines = field virtual_machines { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      openrgb = settings.package;
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = settings.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      look_colors =
        if theme == null then blank_look_colors else palette_look_colors theme.palette;
      inherit (settings.access)
        universal_serial_bus_devices
        inter_integrated_circuit_buses
        ;
      inherit (inter_integrated_circuit_buses)
        peripheral_component_interconnect_devices
        adapter_names
        ;
      port_text = toString settings.server.port;
      detector_names = genAttrs settings.detectors (_: true);
      server_settings = writeText "OpenRGB.json" (toJSON {
        Detectors.detectors = detector_names;
      });
      settings_arguments = [
        "--owner=${service_account}"
        "--group=${service_account}"
        "--mode=0640"
        "${server_settings}"
        "${state_directory}/OpenRGB.json"
      ];
      settings_invocation = invocation install_program settings_arguments;
      passthrough_devices = settings.virtual_machines.devices;
      passthrough_presence = passthrough_devices != [ ];
      pause_invocations = optional passthrough_presence pause_wait;
      server_invocations = pause_invocations ++ [ settings_invocation ];
      guest_hook = {
        name = "lighting";
        devices = passthrough_devices;
        start = invocation pause_path [ "begin" ];
        stop = invocation pause_path [ "end" ];
      };
      server_arguments = [
        "--reuid=${service_account}"
        "--regid=${service_account}"
        "--init-groups"
        "--inh-caps=-all"
        "--bounding-set=-all"
        "--no-new-privs"
        "--"
        "${openrgb}/bin/openrgb"
        "--server"
        "--server-host"
        server_host
        "--server-port"
        port_text
        "--config"
        state_directory
      ];
      server_invocation = invocation setpriv_program server_arguments;
      server_program = invocation_program.executable {
        name = "lighting-server";
        invocations = server_invocations;
        handoff = server_invocation;
      };
      server_service = {
        name = "openrgb";
        log.name = "openrgb";
        invocation = invocation server_program [ ] // {
          environment.HOME = state_directory;
        };
      };
      server_probe = cymenixos.linux.probe {
        name = "openrgb";
        expectation = "openrgb reachable on port ${port_text}";
        text = ''
          : < /dev/tcp/${server_host}/${port_text}
        '';
      };
      bus_devices = peripheral_component_interconnect_devices;
      serial_devices = universal_serial_bus_devices;
      serial_bus_rules = concatMapStrings device_rules serial_devices;
      device_bus_rules = concatMapStrings device_bus_rule bus_devices;
      named_bus_rules = concatMapStrings named_bus_rule adapter_names;
      rule_text = serial_bus_rules + device_bus_rules + named_bus_rules;
      rules = writeTextDir "lib/udev/rules.d/90-openrgb.rules" rule_text;
      bus_presence = bus_devices != [ ] || adapter_names != [ ];
      serial_presence = serial_devices != [ ];
      serial_needs = optional serial_presence serial_need;
      bus_needs = optional bus_presence bus_need;
      needs = serial_needs ++ bus_needs;
      bus_modules = optional bus_presence "i2c-dev";
      local_server = {
        host = server_host;
        inherit (settings.server) port;
      };
      devices = attrValues node.devices;
      client_document = {
        servers = [ local_server ] ++ settings.additional_servers;
        devices = map (device_document look_colors) devices;
      };
      client_configuration = writeText "lighting.json" (toJSON client_document);
      client = writeShellApplication {
        name = "lighting";
        text = ''
          exec ${crate_families.transition}/bin/cymenixos lighting \
            --configuration ${configuration_path} "$@"
        '';
      };
      client_path = "${client}/bin/lighting";
      client_command = command: [
        client_path
        command
      ];
      inherit (node) schedule;
      schedule_task =
        command: name: time:
        let
          client_invocation = invocation client_path [ command ];
        in
        {
          name = "lighting-${name}";
          invocation = client_invocation // {
            environment.XDG_STATE_HOME = schedule_state_directory;
          };
          time = { inherit (time) hour minute; };
        };
      inherit (schedule) illumination darkness;
      illumination_presence = illumination != null;
      darkness_presence = darkness != null;
      illumination_task = schedule_task "on" "illumination" illumination;
      darkness_task = schedule_task "off" "darkness" darkness;
      illumination_tasks = optional illumination_presence illumination_task;
      darkness_tasks = optional darkness_presence darkness_task;
      scheduled_tasks = illumination_tasks ++ darkness_tasks;
    in
    {
      inherit (theme_concern) errors;
      interface = {
        commands = {
          status = client_command "status";
          toggling = client_command "toggle";
          brightness = client_command "brightness";
        };
        realization = {
          services = [ { services = [ server_service ]; } ];
          devices = [ { rules.derivations = [ rules ]; } ];
          drivers = [ { modules.start = bus_modules; } ];
          hypervisor = [ { hooks = optional passthrough_presence guest_hook; } ];
          tasks = [ { tasks = scheduled_tasks; } ];
          authorization = [ { inherit needs; } ];
          probes = [ { probes = [ server_probe ]; } ];
          root = [
            {
              programs = [
                openrgb
                client
              ];
              service_accounts = [
                {
                  name = service_account;
                  home = state_directory;
                }
              ];
              configuration_files = [
                {
                  path = configuration_path;
                  source = "${client_configuration}";
                }
              ];
              phases.transition = [ state_invocation ];
            }
          ];
        };
      };
    };
}

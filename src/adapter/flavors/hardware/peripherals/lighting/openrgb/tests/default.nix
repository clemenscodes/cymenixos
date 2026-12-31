{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    attrValues
    baseNameOf
    concatStringsSep
    head
    match
    tail
    toJSON
    ;
  inherit (cymenixos) filling type;
  inherit (cymenixos.packages) writeText;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/lighting";
  inherit (node.adapters) openrgb;
  memory = {
    controller.name = "Corsair Dominator Titanium RGB DDR5";
    looks.illumination.effect = "Rainbow Wave";
  };
  dependency_outcome =
    dependencies: port_value: value:
    openrgb.implementation {
      node = filling {
        type = node.port.settings;
        value = port_value;
      };
      settings = filling {
        type = openrgb.settings;
        inherit value;
      };
      inherit dependencies;
      collection = { };
      entries = {
        flavor = "desktop";
        adapter = "openrgb";
      };
      manifest = { };
      context = { };
    };
  outcome = dependency_outcome { theme = null; };
  plain_outcome = outcome { devices = { inherit memory; }; } { };
  palette = {
    accent = "#8aadf4";
    shadow = "#181926";
  };
  themed_outcome = dependency_outcome { theme.palette = palette; };
  board = {
    controller.name = "MSI B460M PRO-VDH WIFI (MS-7C83)";
    looks = {
      illumination.effect = "Static";
      darkness.effect = "Static";
    };
  };
  board_look = colors: {
    effect = "Static";
    inherit colors;
    speed_percent = null;
    brightness_percent = null;
    direction = null;
  };
  board_document = illumination: darkness: {
    servers = [
      {
        host = "127.0.0.1";
        port = 6742;
      }
    ];
    devices = [
      {
        controller = {
          name = "MSI B460M PRO-VDH WIFI (MS-7C83)";
          serial = null;
        };
        looks = {
          illumination = board_look illumination;
          darkness = board_look darkness;
        };
        zones = [ ];
      }
    ];
  };
  document_source = document: "${writeText "lighting.json" (toJSON document)}";
  configuration_source =
    implementation:
    (head (received_value implementation "root").configuration_files).source;
  board_value = {
    devices = { inherit board; };
  };
  stated_board_value = {
    devices.board = board // {
      looks = {
        illumination = {
          effect = "Static";
          colors = [ "FF0000" ];
        };
        darkness.effect = "Static";
      };
    };
  };
  received_value =
    implementation: channel: head implementation.interface.realization.${channel};
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  package_name =
    path:
    let
      name = store_name path;
      versioned = match "(.*)-[0-9][^-]*" name;
    in
    if versioned == null then name else head versioned;
  invocation_package = invocation: package_name invocation.program;
  access_settings = {
    access = {
      universal_serial_bus_devices = [
        {
          vendor = "1b1c";
          product = "0c32";
        }
      ];
      inter_integrated_circuit_buses = {
        peripheral_component_interconnect_devices = [ "0000:01:00.0" ];
        adapter_names = [ "SMBus PIIX4 adapter port 0 at 0b00" ];
      };
    };
  };
  access_outcome = outcome { } access_settings;
  rule_text =
    implementation:
    (head (received_value implementation "devices").rules.derivations).text;
  owner_assignments = [
    ''OWNER="openrgb"''
    ''MODE="0660"''
  ];
  rule_line = matches: concatStringsSep ", " (matches ++ owner_assignments);
  rule_lines = map rule_line [
    [
      ''SUBSYSTEM=="hidraw"''
      ''ATTRS{idVendor}=="1b1c"''
      ''ATTRS{idProduct}=="0c32"''
    ]
    [
      ''SUBSYSTEM=="usb"''
      ''ATTR{idVendor}=="1b1c"''
      ''ATTR{idProduct}=="0c32"''
    ]
    [
      ''SUBSYSTEM=="i2c-dev"''
      ''KERNELS=="0000:01:00.0"''
    ]
    [
      ''SUBSYSTEM=="i2c-dev"''
      ''ATTR{name}=="SMBus PIIX4 adapter port 0 at 0b00"''
    ]
  ];
  root_work = implementation: received_value implementation "root";
  hooks = implementation: (received_value implementation "hypervisor").hooks;
  passthrough_outcome = outcome { } {
    virtual_machines.devices = [ "0000:03:00.0" ];
  };
  argument_text = argument: argument.text;
  hook_summary = hook: {
    inherit (hook) name devices;
    start = map argument_text hook.start.arguments;
    stop = map argument_text hook.stop.arguments;
    program = store_name hook.start.program;
  };
  scheduled_outcome = outcome {
    schedule = {
      darkness.hour = 23;
      illumination.hour = 8;
    };
  } { };
  scheduled_tasks = (received_value scheduled_outcome "tasks").tasks;
  task_summary = task: {
    inherit (task) name time;
    inherit (task.invocation) environment;
    program = store_name task.invocation.program;
    arguments = map argument_text task.invocation.arguments;
  };
  access_needs = (received_value access_outcome "authorization").needs;
  need_summary = need: {
    service_account = need.principal.name;
    inherit (need) mechanisms;
    resource = need.resource.name;
    inherit (need.resource.kind) escalations;
  };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = openrgb.settings;
        inherit value;
      }
    );
in
[
  {
    name = "openrgb offers its realization in eight channels of the interface linux";
    outcome = attrNames plain_outcome.interface.realization;
    expectation = [
      "authorization"
      "devices"
      "drivers"
      "hypervisor"
      "probes"
      "root"
      "services"
      "tasks"
    ];
  }
  {
    name = "the init runs the program of invocations of the server of openrgb as its service";
    outcome =
      let
        inherit (received_value plain_outcome "services") services;
        service = head services;
      in
      {
        inherit (service) name;
        program = store_name service.invocation.program;
      };
    expectation = {
      name = "openrgb";
      program = "lighting-server";
    };
  }
  {
    name =
      "the server has its state directory as its home, since OpenRGB creates its default directory"
      + " there before it reads its arguments and aborts where it may not";
    outcome =
      (head (received_value plain_outcome "services").services).invocation.environment
        or { };
    expectation.HOME = "/var/lib/OpenRGB";
  }
  {
    name = "the check of a machine asks the server on its port, which an aborted start never opens";
    outcome = map (probe: {
      inherit (probe) name expectation repetition;
    }) (received_value plain_outcome "probes").probes;
    expectation = [
      {
        name = "openrgb";
        expectation = "openrgb reachable on port 6742";
        repetition = true;
      }
    ];
  }
  {
    name = "a flavor without access gives the server no device";
    outcome = rule_text plain_outcome;
    expectation = "";
  }
  {
    name = "the server owns the controllers and the buses of its access alone";
    outcome = rule_text access_outcome;
    expectation = concatStringsSep "\n" rule_lines + "\n";
  }
  {
    name = "the activation creates the state and loads no kernel module itself";
    outcome = {
      plain_value = map invocation_package (root_work plain_outcome)
      .phases.transition;
      buses = map invocation_package (root_work access_outcome).phases.transition;
    };
    expectation = {
      plain_value = [ "coreutils" ];
      buses = [ "coreutils" ];
    };
  }
  {
    name = "the kernel loads i2c-dev at the start where a bus is stated";
    outcome = {
      plain_value = (received_value plain_outcome "drivers").modules.start;
      buses = (received_value access_outcome "drivers").modules.start;
    };
    expectation = {
      plain_value = [ ];
      buses = [ "i2c-dev" ];
    };
  }
  {
    name = "a flavor without devices for its guests gives the hypervisor no hook";
    outcome = hooks plain_outcome;
    expectation = [ ];
  }
  {
    name = "the server pauses while a guest takes a device it reaches";
    outcome = map hook_summary (hooks passthrough_outcome);
    expectation = [
      {
        name = "lighting";
        devices = [ "0000:03:00.0" ];
        start = [ "begin" ];
        stop = [ "end" ];
        program = "lighting-pause";
      }
    ];
  }
  {
    name = "the server runs as its service account in its state directory";
    outcome = (root_work plain_outcome).service_accounts;
    expectation = [
      {
        name = "openrgb";
        home = "/var/lib/OpenRGB";
      }
    ];
  }
  {
    name = "the root installs openrgb, the client and its configuration";
    outcome = {
      programs = map package_name (root_work plain_outcome).programs;
      configuration = map (file: {
        inherit (file) path;
        source = store_name file.source;
      }) (root_work plain_outcome).configuration_files;
    };
    expectation = {
      programs = [
        "openrgb"
        "lighting"
      ];
      configuration = [
        {
          path = "/etc/lighting/configuration.json";
          source = "lighting.json";
        }
      ];
    };
  }
  {
    name = "openrgb offers the status, the toggle and the brightness of its client as commands";
    outcome = map (command: [ (baseNameOf (head command)) ] ++ tail command) (
      attrValues plain_outcome.interface.commands
    );
    expectation = [
      [
        "lighting"
        "brightness"
      ]
      [
        "lighting"
        "status"
      ]
      [
        "lighting"
        "toggle"
      ]
    ];
  }
  {
    name = "a flavor without a schedule gives the task scheduler no task";
    outcome = (received_value plain_outcome "tasks").tasks;
    expectation = [ ];
  }
  {
    name = "the schedule switches the lighting through the client at its times";
    outcome = map task_summary scheduled_tasks;
    expectation = [
      {
        name = "lighting-illumination";
        program = "lighting";
        arguments = [ "on" ];
        environment.XDG_STATE_HOME = "/var/lib/lighting";
        time = {
          hour = 8;
          minute = 0;
        };
      }
      {
        name = "lighting-darkness";
        program = "lighting";
        arguments = [ "off" ];
        environment.XDG_STATE_HOME = "/var/lib/lighting";
        time = {
          hour = 23;
          minute = 0;
        };
      }
    ];
  }
  {
    name = "a flavor without access needs nothing of the authorization";
    outcome = (received_value plain_outcome "authorization").needs;
    expectation = [ ];
  }
  {
    name = "the server needs its controllers and, as an escalation, its buses";
    outcome = map need_summary access_needs;
    expectation = [
      {
        service_account = "openrgb";
        resource = "lighting_controller";
        escalations = [ ];
        mechanisms = [ "device_rule" ];
      }
      {
        service_account = "openrgb";
        resource = "inter_integrated_circuit_bus";
        escalations = [ "use" ];
        mechanisms = [
          "device_rule"
          "kernel_module"
        ];
      }
    ];
  }
  {
    name = "a look without colors retains them empty without a theme";
    outcome = configuration_source (outcome board_value { });
    expectation = document_source (board_document [ ] [ ]);
  }
  {
    name = "the accent of the theme lights a look without colors and its shadow darkens it";
    outcome = configuration_source (themed_outcome board_value { });
    expectation = document_source (board_document [ "8aadf4" ] [ "181926" ]);
  }
  {
    name = "the colors a look states win over the theme";
    outcome = configuration_source (themed_outcome stated_board_value { });
    expectation = document_source (board_document [ "FF0000" ] [ "181926" ]);
  }
  {
    name = "an exception that declines the theme retains the looks without colors";
    outcome = configuration_source (
      themed_outcome board_value { appearance.theme = null; }
    );
    expectation = document_source (board_document [ ] [ ]);
  }
  {
    name = "an exception of the theme without a theme is an error";
    outcome =
      map (concern_error: concern_error.variant)
        (outcome board_value { appearance.theme.palette.accent = "#ffffff"; }).errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "the server listens on the port 6742 by default";
    outcome =
      (filling {
        type = openrgb.settings;
        value = { };
      }).server.port;
    expectation = 6742;
  }
  {
    name = "a device of the access without its product misses a field";
    outcome = setting_variants {
      access.universal_serial_bus_devices = [ { vendor = "1b1c"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a setting that openrgb does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]

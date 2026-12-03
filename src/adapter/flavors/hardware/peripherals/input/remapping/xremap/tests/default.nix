{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    filter
    head
    match
    readFile
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/input/remapping";
  inherit (node.adapters) xremap;
  modifier_map = {
    name = "CapsLock to Control and Escape";
    key = "CAPSLOCK";
    modifier.key = "CONTROL_L";
    tap.key = "ESC";
  };
  remapping_node =
    modifier_maps:
    filling {
      type = node.port.settings;
      value = { inherit modifier_maps; };
    };
  filled_settings = filling {
    type = xremap.settings;
    value = { };
  };
  outcome =
    modifier_maps:
    xremap.implementation {
      node = remapping_node modifier_maps;
      settings = filled_settings;
      contributions = [ ];
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  receiver_match = key: contribution: contribution.receiver.key == key;
  port_key = key: "flavors.(flavor).${key}";
  received_value =
    modifier_maps: key:
    let
      inherit (outcome modifier_maps) contributions;
      received = filter (receiver_match (port_key key)) contributions;
    in
    (head received).value;
  store_name = path: head (match "/nix/store/[a-z0-9]+-([^/]*).*" "${path}");
  package_name =
    path:
    let
      name = store_name path;
      versioned = match "(.*)-[0-9][^-]*" name;
    in
    if versioned == null then name else head versioned;
  argument_text = argument: argument.text;
  hierarchy = modifier_maps: received_value modifier_maps "base.hierarchy";
  service = head (received_value [ modifier_map ] "startup.init").services;
  authorization_work = received_value [ modifier_map ] "security.authorization";
  inherit (authorization_work) needs;
  need_summary = need: {
    identity = need.principal.name;
    kind = need.resource.kind.name;
    inherit (need) actions mechanisms;
  };
  configuration_source =
    modifier_maps: (head (hierarchy modifier_maps).configuration_files).source;
  same_source =
    left: right: configuration_source left == configuration_source right;
  initramfs = received_value [ modifier_map ] "startup.initramfs";
  second_tap = modifier_map // {
    tap = modifier_map.tap // {
      timeout_milliseconds = 200;
    };
  };
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = xremap.settings;
        inherit value;
      }
    );
in
[
  {
    name = "xremap contributes to five ports of the flavor";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome [ modifier_map ]).contributions;
    expectation = [
      "flavors.(flavor).startup.init"
      "flavors.(flavor).security.authorization"
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).startup.initramfs"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "xremap runs as its own service identity without capabilities";
    outcome = {
      inherit (service) name;
      inherit (service.invocation) program;
      arguments = map argument_text service.invocation.arguments;
    };
    expectation = {
      name = "xremap";
      program = "${cymenixos.packages.util-linux}/bin/setpriv";
      arguments = [
        "--reuid=xremap"
        "--regid=xremap"
        "--init-groups"
        "--inh-caps=-all"
        "--bounding-set=-all"
        "--no-new-privs"
        "--"
        "${filled_settings.package}/bin/xremap"
        "--watch"
        "/etc/xremap/config.yml"
      ];
    };
  }
  {
    name = "xremap needs to read the input devices and to create input devices";
    outcome = map need_summary needs;
    expectation = [
      {
        identity = "xremap";
        kind = "input_devices";
        actions = [ "read" ];
        mechanisms = [
          "group"
          "device_rule"
        ];
      }
      {
        identity = "xremap";
        kind = "input_device_creation";
        actions = [ "create" ];
        mechanisms = [
          "group"
          "device_rule"
        ];
      }
    ];
  }
  {
    name = "the rule of uinput reaches no session";
    outcome = readFile ../foreign_code/uinput.rules;
    expectation =
      concatStringsSep ", " [
        ''SUBSYSTEM=="misc"''
        ''KERNEL=="uinput"''
        ''MODE="0660"''
        ''GROUP="uinput"''
        ''OPTIONS+="static_node=uinput"''
      ]
      + "\n";
  }
  {
    name = "the devices receive the rule that admits the group of uinput";
    outcome =
      map package_name
        (received_value [ modifier_map ] "hardware.devices").rules.files;
    expectation = [ "uinput.rules" ];
  }
  {
    name = "the initramfs loads the module uinput at its start";
    outcome = initramfs.modules.start;
    expectation = [ "uinput" ];
  }
  {
    name = "the hierarchy installs xremap and its account in the groups of input";
    outcome = {
      programs = map package_name (hierarchy [ modifier_map ]).programs;
      inherit (hierarchy [ modifier_map ]) groups service_accounts;
    };
    expectation = {
      programs = [ "xremap" ];
      groups = [
        "uinput"
        "input"
      ];
      service_accounts = [
        {
          name = "xremap";
          groups = [
            "input"
            "uinput"
          ];
        }
      ];
    };
  }
  {
    name = "the configuration is a file at /etc/xremap/config.yml";
    outcome =
      let
        file = head (hierarchy [ modifier_map ]).configuration_files;
      in
      {
        inherit (file) path;
        source = package_name file.source;
      };
    expectation = {
      path = "/etc/xremap/config.yml";
      source = "xremap.yml";
    };
  }
  {
    name = "a modifier map changes the configuration";
    outcome = configuration_source [ ] != configuration_source [ modifier_map ];
    expectation = true;
  }
  {
    name = "a second timeout of the tap changes the configuration";
    outcome = !same_source [ modifier_map ] [ second_tap ];
    expectation = true;
  }
  {
    name = "the same modifier maps yield the same configuration";
    outcome = same_source [ modifier_map ] [ modifier_map ];
    expectation = true;
  }
  {
    name = "a package that is a text is refused";
    outcome = setting_variants { package = "xremap"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting that xremap does not declare is refused";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
]

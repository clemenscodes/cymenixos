{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    elemAt
    head
    match
    ;
  inherit (cymenixos.packages.lib) last;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/devices";
  inherit (node.adapters) eudev;
  settings = filling {
    type = eudev.settings;
    value = { };
  };
  outcome = devices_outcome { };
  devices_outcome =
    devices: device_values:
    eudev.implementation {
      node = filling {
        type = node.port.settings;
        value = devices;
      };
      inherit settings;
      dependencies.realizations.devices = map (value: {
        path = [ "provider" ];
        entry_names = { };
        inherit value;
      }) device_values;
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  received_value =
    device_values: channel:
    head (outcome device_values).interface.realization.${channel};
  store_parts =
    path: match "/nix/store/[a-z0-9]+-(.*)-[0-9][^/-]*(/.*)?" "${path}";
  package_name = path: head (store_parts path);
  package_file = path: elemAt (store_parts path) 1;
  argument_text = argument: argument.text;
  invocation_summary = invocation: {
    arguments = map argument_text invocation.arguments;
    program = package_file invocation.program;
  };
  initramfs_rules = "${cymenixos.packages.eudev}/var/lib/udev/rules.d";
  rules_pattern = "/nix/store/[a-z0-9]+-udev-rules";
  start_invocations = (received_value [ ] "services").phases.start;
  initramfs_work = received_value [ ] "early";
  rules_source =
    device_values:
    let
      root_work = received_value device_values "root";
    in
    (head root_work.configuration_files).source;
  keyboard_rule = {
    rules.files = [
      "/nix/store/aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa-keyboard/70-keyboard.rules"
    ];
  };
  mouse_rule = {
    rules.files = [
      "/nix/store/bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb-mouse/80-mouse.rules"
    ];
  };
  package_rule = {
    rules.derivations = [
      "/nix/store/cccccccccccccccccccccccccccccccc-printer-1.0"
    ];
  };
  virtualization_access.access = [
    {
      kind_name = "hardware_virtualization";
      accounts = [ "alice" ];
      session_marker = null;
    }
  ];
  audio_access.access = [
    {
      kind_name = "audio";
      accounts = [ ];
      session_marker = "uaccess";
    }
  ];
  printer_access.access = [
    {
      kind_name = "printer";
      accounts = [ ];
      session_marker = null;
    }
  ];
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = eudev.settings;
        inherit value;
      }
    );
in
[
  {
    name = "eudev offers its realization in the channels root, services and early";
    outcome = attrNames (outcome [ ]).interface.realization;
    expectation = [
      "early"
      "root"
      "services"
    ];
  }
  {
    name = "the initramfs receives the daemon, the trigger and the settlement of eudev";
    outcome = map invocation_summary initramfs_work.phases.devices;
    expectation = [
      {
        arguments = [
          "--parents"
          "/etc/udev"
        ];
        program = "/bin/mkdir";
      }
      {
        arguments = [
          "--symbolic"
          "--no-target-directory"
          initramfs_rules
          "/etc/udev/rules.d"
        ];
        program = "/bin/ln";
      }
      {
        arguments = [
          "--daemon"
          "--resolve-names=never"
        ];
        program = "/bin/udevd";
      }
      {
        arguments = [
          "trigger"
          "--action=add"
        ];
        program = "/bin/udevadm";
      }
      {
        arguments = [ "settle" ];
        program = "/bin/udevadm";
      }
    ];
  }
  {
    name = "the daemon of the initramfs ends once every other early invocation has run";
    outcome = map invocation_summary initramfs_work.phases.completion;
    expectation = [
      {
        arguments = [
          "control"
          "--exit"
        ];
        program = "/bin/udevadm";
      }
    ];
  }
  {
    name = "the root states the groups of the device nodes";
    outcome = (received_value [ ] "root").groups;
    expectation = [
      "audio"
      "cdrom"
      "clock"
      "dialout"
      "disk"
      "input"
      "kmem"
      "kvm"
      "lp"
      "render"
      "sgx"
      "tape"
      "tty"
      "video"
      "game_controller"
      "tss"
    ];
  }
  {
    name = "a static access makes its accounts members of the groups of its kind";
    outcome = (received_value [ virtualization_access ] "root").memberships;
    expectation = [
      {
        group = "kvm";
        account = "alice";
      }
    ];
  }
  {
    name = "an access to the devices of a kind changes the rules";
    outcome = rules_source [ ] != rules_source [ audio_access ];
    expectation = true;
  }
  {
    name = "an access to a kind eudev does not know is a mechanism absence";
    outcome = map (error: error.resource_name) (outcome [ printer_access ]).errors;
    expectation = [ "printer" ];
  }
  {
    name = "the init starts the daemon, then the triggers, then the settlement";
    outcome = map invocation_summary start_invocations;
    expectation = [
      {
        arguments = [ "--daemon" ];
        program = "/bin/udevd";
      }
      {
        arguments = [
          "trigger"
          "--action=add"
          "--attr-nomatch=dm/name"
        ];
        program = "/bin/udevadm";
      }
      {
        arguments = [
          "trigger"
          "--action=change"
          "--attr-match=dm/name"
        ];
        program = "/bin/udevadm";
      }
      {
        arguments = [ "settle" ];
        program = "/bin/udevadm";
      }
    ];
  }
  {
    name = "the daemon and the triggers come from the package eudev";
    outcome = map (invocation: package_name invocation.program) start_invocations;
    expectation = [
      "eudev"
      "eudev"
      "eudev"
      "eudev"
    ];
  }
  {
    name = "the rules are one directory at /etc/udev/rules.d";
    outcome = map (file: file.path) (received_value [ ] "root").configuration_files;
    expectation = [ "/etc/udev/rules.d" ];
  }
  {
    name = "the source of the rules is the derivation udev-rules";
    outcome = match rules_pattern (rules_source [ ]) != null;
    expectation = true;
  }
  {
    name = "a rule file that a port offers changes the rules";
    outcome = rules_source [ ] != rules_source [ keyboard_rule ];
    expectation = true;
  }
  {
    name = "a second rule file changes the rules again";
    outcome =
      rules_source [ keyboard_rule ] != rules_source [
        keyboard_rule
        mouse_rule
      ];
    expectation = true;
  }
  {
    name = "a package of rules that a port offers changes the rules";
    outcome = rules_source [ ] != rules_source [ package_rule ];
    expectation = true;
  }
  {
    name = "the same offers yield the same rules";
    outcome = rules_source [ keyboard_rule ] == rules_source [ keyboard_rule ];
    expectation = true;
  }
  {
    name = "a setting of eudev is refused because it declares none";
    outcome = setting_variants { unknown = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a flavor states no rules and no bound of the settlement by default";
    outcome = filling {
      type = node.port.settings;
      value = { };
    };
    expectation = {
      rules = { };
      settlement.time_bound = null;
    };
  }
  {
    name = "a bound of the settlement reaches both settlements in seconds";
    outcome =
      let
        bounded = devices_outcome {
          settlement.time_bound.milliseconds = 30000;
        } [ ];
        received_offer = channel: head bounded.interface.realization.${channel};
        settlement_arguments =
          invocations: map argument_text (last invocations).arguments;
      in
      {
        start = settlement_arguments (received_offer "services").phases.start;
        early = settlement_arguments (received_offer "early").phases.devices;
      };
    expectation = {
      start = [
        "settle"
        "--timeout=30"
      ];
      early = [
        "settle"
        "--timeout=30"
      ];
    };
  }
  {
    name = "a rule of the flavor changes the rules";
    outcome =
      let
        machine_rules = devices_outcome {
          rules."70-wake" = ''ACTION=="add", ATTR{power/wakeup}="disabled"'';
        } [ ];
        root_work = head machine_rules.interface.realization.root;
      in
      (head root_work.configuration_files).source == rules_source [ ];
    expectation = false;
  }
]

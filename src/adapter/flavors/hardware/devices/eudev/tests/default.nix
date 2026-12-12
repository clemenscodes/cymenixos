{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/devices";
  inherit (node.adapters) eudev;
  settings = filling {
    type = eudev.settings;
    value = { };
  };
  outcome = devices_outcome { };
  devices_outcome =
    devices: contributions:
    eudev.implementation {
      node = filling {
        type = node.port.settings;
        value = devices;
      };
      inherit settings contributions;
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  receiver_key = contribution: contribution.receiver.key;
  receiver_match = key: contribution: receiver_key contribution == key;
  received_value =
    contributions: key:
    (head (
      filter (receiver_match "flavors.(flavor).${key}") (outcome contributions)
      .contributions
    )).value;
  store_parts =
    path: match "/nix/store/[a-z0-9]+-(.*)-[0-9][^/-]*(/.*)?" "${path}";
  package_name = path: head (store_parts path);
  package_file = path: elemAt (store_parts path) 1;
  argument_text = argument: argument.text;
  step_summary = step: {
    inherit (step) name;
    predecessors = step.predecessors or [ ];
    arguments = map argument_text step.invocation.arguments;
    program = package_file step.invocation.program;
  };
  rules_pattern = "/nix/store/[a-z0-9]+-udev-rules";
  inherit (received_value [ ] "startup.init") start_steps;
  initramfs_work = received_value [ ] "startup.initramfs";
  step_name = step: step.name;
  rules_source =
    contributions:
    let
      hierarchy = received_value contributions "base.hierarchy";
    in
    (head hierarchy.configuration_files).source;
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
    name = "eudev contributes to the hierarchy, the init and the initramfs";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome [ ]).contributions;
    expectation = [
      "flavors.(flavor).base.hierarchy"
      "flavors.(flavor).startup.init"
      "flavors.(flavor).startup.initramfs"
    ];
  }
  {
    name = "the initramfs receives the daemon, the trigger and the settlement of eudev";
    outcome = map step_name initramfs_work.steps.devices;
    expectation = [
      "device_rule_directory"
      "device_rules"
      "device_daemon"
      "device_trigger"
      "device_settlement"
    ];
  }
  {
    name = "the daemon of the initramfs ends once every other early step has run";
    outcome = map step_summary initramfs_work.steps.completion;
    expectation = [
      {
        name = "device_daemon_exit";
        predecessors = [ ];
        arguments = [
          "control"
          "--exit"
        ];
        program = "/bin/udevadm";
      }
    ];
  }
  {
    name = "the hierarchy states the groups of the device nodes";
    outcome = (received_value [ ] "base.hierarchy").groups;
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
    outcome =
      (received_value [ virtualization_access ] "base.hierarchy").memberships;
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
    outcome = map step_summary start_steps;
    expectation = [
      {
        name = "device_daemon";
        predecessors = [ ];
        arguments = [ "--daemon" ];
        program = "/bin/udevd";
      }
      {
        name = "device_trigger";
        predecessors = [ "device_daemon" ];
        arguments = [
          "trigger"
          "--action=add"
          "--attr-nomatch=dm/name"
        ];
        program = "/bin/udevadm";
      }
      {
        name = "device_mapper_trigger";
        predecessors = [ "device_trigger" ];
        arguments = [
          "trigger"
          "--action=change"
          "--attr-match=dm/name"
        ];
        program = "/bin/udevadm";
      }
      {
        name = "device_settlement";
        predecessors = [ "device_mapper_trigger" ];
        arguments = [ "settle" ];
        program = "/bin/udevadm";
      }
    ];
  }
  {
    name = "the daemon and the triggers come from the package eudev";
    outcome = map (step: package_name step.invocation.program) start_steps;
    expectation = [
      "eudev"
      "eudev"
      "eudev"
      "eudev"
    ];
  }
  {
    name = "the rules are one directory at /etc/udev/rules.d";
    outcome =
      map (file: file.path)
        (received_value [ ] "base.hierarchy").configuration_files;
    expectation = [ "/etc/udev/rules.d" ];
  }
  {
    name = "the source of the rules is the derivation udev-rules";
    outcome = match rules_pattern (rules_source [ ]) != null;
    expectation = true;
  }
  {
    name = "a rule file that a port contributes changes the rules";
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
    name = "a package of rules that a port contributes changes the rules";
    outcome = rules_source [ ] != rules_source [ package_rule ];
    expectation = true;
  }
  {
    name = "the same contributions yield the same rules";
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
        received =
          key:
          (head (filter (receiver_match "flavors.(flavor).${key}") bounded.contributions))
          .value;
        settlement_arguments =
          steps:
          map argument_text
            (head (filter (step: step.name == "device_settlement") steps))
            .invocation.arguments;
      in
      {
        start = settlement_arguments (received "startup.init").start_steps;
        early = settlement_arguments (received "startup.initramfs").steps.devices;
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
        hierarchy =
          (head (
            filter (receiver_match "flavors.(flavor).base.hierarchy") machine_rules.contributions
          )).value;
      in
      (head hierarchy.configuration_files).source == rules_source [ ];
    expectation = false;
  }
]

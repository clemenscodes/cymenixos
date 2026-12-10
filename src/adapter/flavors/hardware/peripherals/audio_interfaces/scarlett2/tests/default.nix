{ cymenixos, ... }:
let
  inherit (builtins)
    concatStringsSep
    filter
    head
    isString
    split
    ;
  inherit (cymenixos) filling;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/audio_interfaces";
  inherit (node.adapters) scarlett2;
  outcome =
    devices:
    scarlett2.implementation {
      node = filling {
        type = node.port.settings;
        value = { inherit devices; };
      };
      settings = { };
      contributions = [ ];
      dependencies = { };
      collection = { };
      entries = {
        flavor = "desktop";
        adapter = "scarlett2";
      };
      manifest = { };
      context = { };
    };
  received_rules =
    devices: (head (outcome devices).contributions).value.rules.derivations;
  rule_text = devices: (head (received_rules devices)).text;
  program_pattern = "/nix/store/[a-z0-9]+-scarlett2-controls/bin/[a-z0-9-]+";
  placeholder_text =
    text:
    let
      parts = split program_pattern text;
      text_parts = filter isString parts;
    in
    concatStringsSep "@controls@" text_parts;
  rule_lines =
    devices:
    let
      text = placeholder_text (rule_text devices);
      lines = split "\n" text;
    in
    filter isString lines;
  serial = "S2AJV133401118";
  microphone = {
    position = 1;
    controls = {
      gain_decibels = 35;
      phantom_power = "supply";
      clip_protection = "activity";
    };
  };
  studio = {
    inherit serial;
    inputs = { inherit microphone; };
  };
  muted_microphone = microphone // {
    controls = {
      phantom_power = "absence";
      clip_protection = "inactivity";
    };
  };
  muted_studio = studio // {
    inputs.microphone = muted_microphone;
  };
  control_line =
    requests:
    let
      run_value = concatStringsSep " " ([ "@controls@ %n ${serial}" ] ++ requests);
    in
    concatStringsSep ", " [
      ''ACTION=="add", SUBSYSTEM=="sound", KERNEL=="controlC*"''
      ''ATTRS{idVendor}=="1235", ATTRS{serial}=="${serial}"''
      ''RUN+="${run_value}"''
    ];
  power_line = concatStringsSep ", " [
    ''ACTION=="add", SUBSYSTEM=="usb", ENV{DEVTYPE}=="usb_device"''
    ''ATTR{idVendor}=="1235", ATTR{serial}=="${serial}"''
    ''ATTR{power/autosuspend}="-1", ATTR{power/control}="on"''
  ];
in
[
  {
    name = "scarlett2 contributes to the devices alone";
    outcome =
      map (contribution: contribution.receiver.key)
        (outcome { inherit studio; }).contributions;
    expectation = [ "flavors.(flavor).hardware.devices" ];
  }
  {
    name = "the devices receive one file of rules";
    outcome = map (rules: rules.name) (received_rules {
      inherit studio;
    });
    expectation = [ "90-scarlett2.rules" ];
  }
  {
    name = "a flavor without interfaces receives an empty file of rules";
    outcome = rule_text { };
    expectation = "";
  }
  {
    name = "an interface sets its phantom power, its gain and its clip protection";
    outcome = rule_lines { inherit studio; };
    expectation = [
      (control_line [
        "'Line In 1 Phantom Power Capture Switch=on'"
        "'Line In 1 Gain Capture Volume=35'"
        "'Line In 1 Safe Capture Switch=on'"
      ])
      power_line
      ""
    ];
  }
  {
    name = "the absence of phantom power and of clip protection is off";
    outcome = rule_lines { studio = muted_studio; };
    expectation = [
      (control_line [
        "'Line In 1 Phantom Power Capture Switch=off'"
        "'Line In 1 Safe Capture Switch=off'"
      ])
      power_line
      ""
    ];
  }
  {
    name = "an interface without controls keeps them and stays powered";
    outcome = rule_lines { studio = { inherit serial; }; };
    expectation = [
      (control_line [ ])
      power_line
      ""
    ];
  }
]

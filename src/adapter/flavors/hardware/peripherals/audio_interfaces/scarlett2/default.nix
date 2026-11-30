{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    attrValues
    concatMap
    concatStringsSep
    readFile
    toString
    ;
  inherit (packages)
    alsa-utils
    coreutils
    lib
    writeShellApplication
    writeTextDir
    ;
  inherit (lib) concatStrings optional;
  inherit (core.module_system) adapter contribution;
  controls_program = writeShellApplication {
    name = "scarlett2-controls";
    runtimeInputs = [
      alsa-utils
      coreutils
    ];
    text = readFile ./controls.sh;
  };
  controls_path = "${controls_program}/bin/scarlett2-controls";
  switch_states = {
    absence = "off";
    supply = "on";
    inactivity = "off";
    activity = "on";
  };
  vendor_identifier = "1235";
  rule_line = matches: concatStringsSep ", " matches + "\n";
  control_requests =
    input:
    let
      inherit (input) controls;
      position = toString input.position;
      request = control: value: "'Line In ${position} ${control}=${value}'";
      gain_presence = controls.gain_decibels != null;
      phantom_presence = controls.phantom_power != null;
      clip_presence = controls.clip_protection != null;
      gain_value = toString controls.gain_decibels;
      phantom_value = switch_states.${controls.phantom_power};
      clip_value = switch_states.${controls.clip_protection};
      phantom_request = request "Phantom Power Capture Switch" phantom_value;
      gain_request = request "Gain Capture Volume" gain_value;
      clip_request = request "Safe Capture Switch" clip_value;
    in
    optional phantom_presence phantom_request
    ++ optional gain_presence gain_request
    ++ optional clip_presence clip_request;
  device_rules =
    device:
    let
      inherit (device) serial;
      inputs = attrValues device.inputs;
      requests = concatMap control_requests inputs;
      program_arguments = [
        controls_path
        "%n"
        serial
      ]
      ++ requests;
      invocation = concatStringsSep " " program_arguments;
      control_matches = [
        ''ACTION=="add"''
        ''SUBSYSTEM=="sound"''
        ''KERNEL=="controlC*"''
        ''ATTRS{idVendor}=="${vendor_identifier}"''
        ''ATTRS{serial}=="${serial}"''
        ''RUN+="${invocation}"''
      ];
      power_matches = [
        ''ACTION=="add"''
        ''SUBSYSTEM=="usb"''
        ''ENV{DEVTYPE}=="usb_device"''
        ''ATTR{idVendor}=="${vendor_identifier}"''
        ''ATTR{serial}=="${serial}"''
        ''ATTR{power/autosuspend}="-1"''
        ''ATTR{power/control}="on"''
      ];
    in
    rule_line control_matches + rule_line power_matches;
in
adapter {
  port = ports.flavors.hardware.peripherals.audio_interfaces;
  name = "scarlett2";
  receivers = [ ports.flavors.hardware.devices ];
  implementation =
    { node, ... }:
    let
      devices = attrValues node.devices;
      device_texts = map device_rules devices;
      rule_text = concatStrings device_texts;
      rules = writeTextDir "lib/udev/rules.d/90-scarlett2.rules" rule_text;
    in
    {
      contributions = [
        (contribution ports.flavors.hardware.devices {
          rules.derivations = [ rules ];
        })
      ];
    };
}

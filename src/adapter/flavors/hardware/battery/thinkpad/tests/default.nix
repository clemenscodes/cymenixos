{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    elemAt
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/battery";
  inherit (node.adapters) thinkpad;
  device_implementation =
    device: value:
    thinkpad.implementation {
      node = {
        charge = {
          start = 75;
          stop = 80;
        };
        inherit device;
      };
      settings = filling {
        type = thinkpad.settings;
        inherit value;
      };
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  implementation = device_implementation "BAT1";
  realization = value: (implementation value).interface.realization;
  kernel_modules = value: (head (realization value).drivers).modules;
  charge_invocation =
    value: head (head (realization value).root).phases.transition;
  argument_text = argument: argument.text;
  charge_arguments = value: map argument_text (charge_invocation value).arguments;
  store_parts = path: match "/nix/store/[a-z0-9]+-(.*)(/bin/.*)" "${path}";
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = thinkpad.settings;
        inherit value;
      }
    );
in
[
  {
    name =
      "thinkpad offers its realization in the channels drivers and root, and its removal in the"
      + " channel emulation";
    outcome = attrNames (realization { });
    expectation = [
      "drivers"
      "emulation"
      "root"
    ];
  }
  {
    name = "the kernel loads thinkpad_acpi at the start without options by default";
    outcome = kernel_modules { };
    expectation = {
      start = [ "thinkpad_acpi" ];
      configuration = [ ];
    };
  }
  {
    name = "thinkpad asserts the model where the firmware does not state it";
    outcome = kernel_modules { recognition = "assertion"; };
    expectation = {
      start = [ "thinkpad_acpi" ];
      configuration = [ "options thinkpad_acpi force_load=1" ];
    };
  }
  {
    name = "thinkpad sets the charge in an invocation of the transition of every activation";
    outcome = charge_arguments { };
    expectation = [
      "75"
      "80"
      "/sys"
    ];
  }
  {
    name = "the invocation retries every 500 ms for 10 s until the battery is there";
    outcome = (charge_invocation { }).retry;
    expectation = {
      interval.milliseconds = 500;
      time_bound.milliseconds = 10000;
    };
  }
  {
    name = "a battery without thresholds never ends the start";
    outcome = (charge_invocation { }).necessity;
    expectation = "none";
  }
  {
    name = "the invocation runs the program battery-charge";
    outcome = elemAt (store_parts (charge_invocation { }).program) 1;
    expectation = "/bin/battery-charge";
  }
  {
    name = "thinkpad refuses a recognition beside firmware and assertion";
    outcome = setting_variants { recognition = "guess"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "thinkpad offers the battery of the node as its device";
    outcome = (implementation { }).interface.device;
    expectation = "BAT1";
  }
  {
    name = "thinkpad offers its first battery where the node names none";
    outcome = (device_implementation null { }).interface.device;
    expectation = "BAT0";
  }
]

{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    head
    parseDrvName
    ;
  inherit (cymenixos.packages.lib) hasInfix;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/input/pointers";
  inherit (node.adapters) openrazer;
  outcome = openrazer.implementation {
    node = { };
    settings = { };
    contributions = [ ];
    dependencies = { };
    collection = { };
    entries = {
      flavor = "desktop";
      adapter = "openrazer";
    };
    manifest = { };
    context = { };
  };
  receiver_key = contribution: contribution.receiver.key;
  received_value =
    key:
    let
      receiver_match =
        contribution: receiver_key contribution == "flavors.(flavor).${key}";
    in
    (head (filter receiver_match outcome.contributions)).value;
  devices = received_value "hardware.devices";
  rules_package = head devices.rules.derivations;
  build_text = rules_package.buildCommand;
  program_name = program: (parseDrvName program.name).name;
in
[
  {
    name = "openrazer contributes to the device manager, the kernel and the hierarchy";
    outcome = map receiver_key outcome.contributions;
    expectation = [
      "flavors.(flavor).hardware.devices"
      "flavors.(flavor).startup.kernel"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "openrazer names every device of Razer as a pointer to configure";
    outcome = devices.kinds;
    expectation = [
      {
        name = "pointer_configuration";
        matches = [ ''SUBSYSTEMS=="usb|input|hid", ATTRS{idVendor}=="1532"'' ];
      }
    ];
  }
  {
    name = "openrazer builds its drivers for the kernel of the flavor";
    outcome = (received_value "startup.kernel").modules.sets;
    expectation = [ { path = [ "openrazer" ]; } ];
  }
  {
    name = "the rules of openrazer give the group of the resource kind in place of plugdev";
    outcome = {
      group = hasInfix "--replace-fail plugdev pointer_configuration" build_text;
      mount_path = hasInfix "--replace-fail razer_mount \"$mount_program\"" build_text;
    };
    expectation = {
      group = true;
      mount_path = true;
    };
  }
  {
    name = "openrazer gives the flavor its daemon and Polychromatic";
    outcome = map program_name (received_value "base.hierarchy").programs;
    expectation = [
      "openrazer-daemon"
      "polychromatic"
    ];
  }
]

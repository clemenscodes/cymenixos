{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    head
    parseDrvName
    ;
  inherit (cymenixos.packages.lib) hasInfix;
  node = cymenixos.tree.nodes."flavors/hardware/peripherals/input/pointers";
  inherit (node.adapters) openrazer;
  outcome = openrazer.implementation {
    node = { };
    settings = { };
    dependencies = { };
    collection = { };
    entries = {
      flavor = "desktop";
      adapter = "openrazer";
    };
    manifest = { };
    context = { };
  };
  inherit (outcome.interface) realization;
  received_value = channel: head realization.${channel};
  devices = received_value "devices";
  rules_package = head devices.rules.derivations;
  build_text = rules_package.buildCommand;
  program_name = program: (parseDrvName program.name).name;
in
[
  {
    name = "openrazer offers its realization in the channels devices, drivers and root";
    outcome = attrNames realization;
    expectation = [
      "devices"
      "drivers"
      "root"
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
    outcome = (received_value "drivers").modules.sets;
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
    outcome = map program_name (received_value "root").programs;
    expectation = [
      "openrazer-daemon"
      "polychromatic"
    ];
  }
]

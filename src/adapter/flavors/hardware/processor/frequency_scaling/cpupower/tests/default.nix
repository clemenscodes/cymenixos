{ cymenixos, ... }:
let
  inherit (builtins) attrNames head;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/processor/frequency_scaling";
  inherit (node.adapters) cpupower;
  settings = filling {
    type = cpupower.settings;
    value.governor = "performance";
  };
  outcome = cpupower.implementation {
    node = { };
    inherit settings;
    dependencies = { };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  inherit (outcome.interface) realization;
  root_work = head realization.root;
  governor_invocation = head root_work.phases.transition;
  argument_text = argument: argument.text;
  setting_variants =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = cpupower.settings;
        inherit value;
      }
    );
in
[
  {
    name =
      "cpupower offers its realization in the channel root, and its removal in the channel"
      + " emulation";
    outcome = {
      channels = attrNames realization;
      inherit (cpupower) realizations kernel_interfaces;
    };
    expectation = {
      channels = [
        "emulation"
        "root"
      ];
      realizations = [
        "root"
        "emulation"
      ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "a processor without the governor never ends the start";
    outcome = governor_invocation.necessity;
    expectation = "none";
  }
  {
    name = "cpupower sets its governor in an invocation of the transition of every activation";
    outcome = map argument_text governor_invocation.arguments;
    expectation = [ "performance" ];
  }
  {
    name = "cpupower refuses a governor the kernel does not offer and takes no setting besides";
    outcome = map setting_variants [
      { governor = "turbo"; }
      {
        governor = "performance";
        unknown = true;
      }
    ];
    expectation = [
      [ "type_mismatch" ]
      [ "field_excess" ]
    ];
  }
]

{ cymenixos, ... }:
let
  inherit (builtins) filter head;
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
    contributions = [ ];
    dependencies = { };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  receiver_key = contribution: contribution.receiver.key;
  hierarchy_key = "flavors.(flavor).base.hierarchy";
  hierarchy_match = contribution: receiver_key contribution == hierarchy_key;
  hierarchy = (head (filter hierarchy_match outcome.contributions)).value;
  step = head hierarchy.steps.transition;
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
    name = "cpupower contributes to the hierarchy alone";
    outcome = map receiver_key outcome.contributions;
    expectation = [ hierarchy_key ];
  }
  {
    name = "cpupower sets its governor in a step of every activation";
    outcome = {
      inherit (step) name;
      arguments = map argument_text step.invocation.arguments;
      inherit (step) predecessors;
    };
    expectation = {
      name = "processor_governor";
      arguments = [
        "frequency-set"
        "--governor"
        "performance"
      ];
      predecessors = [ "activation" ];
    };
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

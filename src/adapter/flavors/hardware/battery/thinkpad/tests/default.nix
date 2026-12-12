{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    filter
    head
    match
    ;
  inherit (cymenixos) filling type;
  node = cymenixos.tree.nodes."flavors/hardware/battery";
  inherit (node.adapters) thinkpad;
  implementation =
    value:
    thinkpad.implementation {
      node = {
        charge = {
          start = 75;
          stop = 80;
        };
        device = "BAT1";
      };
      settings = filling {
        type = thinkpad.settings;
        inherit value;
      };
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
  charge_step =
    value:
    head (head (filter hierarchy_match (implementation value).contributions))
      .value.steps.transition;
  argument_text = argument: argument.text;
  step_arguments =
    value: map argument_text (charge_step value).invocation.arguments;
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
    name = "thinkpad contributes to the hierarchy alone";
    outcome = map receiver_key (implementation { }).contributions;
    expectation = [ hierarchy_key ];
  }
  {
    name = "thinkpad sets the charge in a step of every activation";
    outcome = {
      inherit (charge_step { }) name predecessors;
      arguments = step_arguments { };
    };
    expectation = {
      name = "battery_charge";
      predecessors = [ "activation" ];
      arguments = [
        "firmware"
        "75"
        "80"
      ];
    };
  }
  {
    name = "thinkpad asserts the model where the firmware does not state it";
    outcome = head (step_arguments {
      recognition = "assertion";
    });
    expectation = "assertion";
  }
  {
    name = "the step retries every 500 ms for 10 s until the battery is there";
    outcome = (charge_step { }).retry;
    expectation = {
      interval.milliseconds = 500;
      time_bound.milliseconds = 10000;
    };
  }
  {
    name = "the step runs the program battery-charge";
    outcome = elemAt (store_parts (charge_step { }).invocation.program) 1;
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
]

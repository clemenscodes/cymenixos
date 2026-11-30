{ core, platform }:
let
  inherit (core.module_system) type;
  message_bus = import ../. { inherit core platform; };
  marker_name = marker: marker.name;
  errors =
    stated_type: value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = stated_type;
        inherit value;
      }
    );
  provider = {
    type = "derivation";
    outPath = "/provider";
  };
in
[
  {
    name = "the message bus of a flavor is an option";
    outcome = message_bus.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the message bus needs a reboot";
    outcome = message_bus.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the message bus loses no contribution";
    outcome = message_bus.reception.presence.name;
    expectation = "requirement";
  }
  {
    name = "the message bus belongs to the machine";
    outcome = map marker_name message_bus.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a setting of the port of the message bus is unknown";
    outcome = errors message_bus.settings { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the message bus receives the derivations of its providers";
    outcome = errors message_bus.reception.structure {
      providers = [ provider ];
    };
    expectation = [ ];
  }
  {
    name = "a provider of the message bus that is no derivation is a mismatch";
    outcome = errors message_bus.reception.structure {
      providers = [ "/provider" ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "work for the message bus without its providers conforms";
    outcome = errors message_bus.reception.structure { };
    expectation = [ ];
  }
]

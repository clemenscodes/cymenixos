{ cymenixos, ... }:
let
  processor = import ../. { inherit cymenixos; };
in
[
  {
    name = "a machine must state its processor, and the machine marker binds it";
    outcome = {
      presence = processor.presence.name;
      markers = map (marker: marker.name) processor.markers;
    };
    expectation = {
      presence = "requirement";
      markers = [ cymenixos.authority.machine_marker.name ];
    };
  }
  {
    name = "a change of the adapter of the processor needs a reboot";
    outcome = processor.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "a processor has no settings and no entry";
    outcome = {
      inherit (processor.settings) fields;
      inherit (processor) entry;
    };
    expectation = {
      fields = { };
      entry = null;
    };
  }
]

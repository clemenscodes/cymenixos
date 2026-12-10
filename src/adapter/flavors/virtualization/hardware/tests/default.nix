{ cymenixos, ... }:
let
  hardware = import ../. { inherit cymenixos; };
in
[
  {
    name = "the virtual hardware is no requirement of a flavor";
    outcome = hardware.presence.name;
    expectation = "option";
  }
  {
    name = "replacing the virtual hardware costs a reboot";
    outcome = hardware.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the virtual hardware belongs to the machine";
    outcome = map (marker: marker.name) hardware.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the virtual hardware is a list of adapters without a setting";
    outcome = {
      cardinality = hardware.adapters.name;
      inherit (hardware) entry;
      settings = hardware.settings.fields;
    };
    expectation = {
      cardinality = "list";
      entry = null;
      settings = { };
    };
  }
]

{ cymenixos, ... }:
let
  synthesizer = import ../. {
    cymenixos = cymenixos // {
      ports = { };
    };
  };
in
[
  {
    name = "the speech synthesizer is an option of the flavor";
    outcome = synthesizer.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the speech synthesizer costs an activation";
    outcome = synthesizer.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the speech synthesizer belongs to the machine";
    outcome = map (marker: marker.name) synthesizer.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "the speech synthesizer has no entry and no setting";
    outcome = {
      inherit (synthesizer) entry;
      settings = synthesizer.settings.fields;
    };
    expectation = {
      entry = null;
      settings = { };
    };
  }
]

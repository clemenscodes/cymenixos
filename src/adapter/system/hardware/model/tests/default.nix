{ cymenixos, ... }:
let
  model = import ../. { inherit cymenixos; };
in
[
  {
    name = "a machine may leave out its model, and the machine marker binds it";
    outcome = {
      presence = model.presence.name;
      markers = map (marker: marker.name) model.markers;
    };
    expectation = {
      presence = "option";
      markers = [ cymenixos.authority.machine_marker.name ];
    };
  }
  {
    name = "a change of the adapter of the model needs a reboot";
    outcome = model.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "a model is a list of adapters without settings";
    outcome = {
      inherit (model.settings) fields;
      cardinality = model.adapters.name;
      inherit (model) entry;
    };
    expectation = {
      fields = { };
      cardinality = "list";
      entry = null;
    };
  }
]

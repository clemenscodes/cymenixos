{ core }:
let
  model = import ../. { inherit core; };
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
      markers = [ core.authority.machine_marker.name ];
    };
  }
  {
    name = "a change of the adapter of the model needs a reboot";
    outcome = model.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "a model has no settings and no entry";
    outcome = {
      fields = model.settings.fields;
      inherit (model) entry;
    };
    expectation = {
      fields = { };
      entry = null;
    };
  }
]

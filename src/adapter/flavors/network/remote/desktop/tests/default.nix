{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) type;
  inherit (cymenixos.tree.ports.flavors.network.remote) desktop;
  errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = desktop.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a remote desktop states no setting of its own";
    outcome = attrNames desktop.settings.fields;
    expectation = [ ];
  }
  {
    name = "an empty remote desktop conforms";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "a remote desktop is no setting that the port does not declare";
    outcome = errors { region = null; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a remote desktop is an option of the flavor";
    outcome = desktop.adapters.name;
    expectation = "list";
  }
  {
    name = "a flavor selects its remote desktops side by side as a list of adapters";
    outcome = {
      cardinality = desktop.adapters.name;
      inherit (desktop) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a remote desktop belongs to the machine";
    outcome = map (marker: marker.name) desktop.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name = "a remote desktop reads nothing of its flavor, since its adapter states that";
    outcome = attrNames desktop.dependencies;
    expectation = [ ];
  }
  {
    name = "the cost of a remote desktop is its activation";
    outcome = desktop.adapter_cost.name;
    expectation = "activation";
  }
]

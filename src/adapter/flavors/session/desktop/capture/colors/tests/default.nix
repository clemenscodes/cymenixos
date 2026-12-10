{ cymenixos, ... }:
let
  inherit (cymenixos.tree.ports.flavors.session.desktop.capture) colors;
  marker_name = marker: marker.name;
in
[
  {
    name = "a flavor may leave out the pickers of colors";
    outcome = colors.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of a picker of colors needs an activation";
    outcome = colors.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a picker of colors is a role of an account";
    outcome = map marker_name colors.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor selects its pickers of colors side by side as a list of adapters";
    outcome = {
      cardinality = colors.adapters.name;
      inherit (colors) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
]

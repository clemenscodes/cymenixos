{ cymenixos, ... }:
let
  inherit (cymenixos.tree.ports.flavors.session.desktop.capture) colors;
  marker_name = marker: marker.name;
in
[
  {
    name = "the capture of colors of a flavor is an option";
    outcome = colors.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the colors needs an activation";
    outcome = colors.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the colors are a role of an account";
    outcome = map marker_name colors.markers;
    expectation = [ "authority.account" ];
  }
]

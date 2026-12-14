{ cymenixos, ... }:
let
  inherit (cymenixos.tree.ports.flavors.session.desktop) authentication;
  marker_name = marker: marker.name;
in
[
  {
    name = "the authentication agent of a flavor is an option";
    outcome = authentication.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the adapter of the authentication agent needs an activation";
    outcome = authentication.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the authentication agent is a role of an account";
    outcome = map marker_name authentication.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the authentication agent has no entries";
    outcome = authentication.entry;
    expectation = null;
  }
  {
    name = "the authentication agent depends on no port";
    outcome = authentication.dependencies;
    expectation = { };
  }
  {
    name = "the authentication agent offers its agent, the command a desktop starts";
    outcome = builtins.attrNames authentication.interface.fields;
    expectation = [ "agent" ];
  }
]

{ cymenixos }:
let
  inherit (builtins) mapAttrs;
  inherit (cymenixos.tree.ports.flavors.applications.network)
    virtual_private_network
    ;
  marker_name = marker: marker.name;
  dependency_key = _: dependency: dependency.port.key;
in
[
  {
    name = "the virtual private network of a person is an option of a flavor";
    outcome = virtual_private_network.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the virtual private network of a person needs an activation";
    outcome = virtual_private_network.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the virtual private network of a person is a role of an account";
    outcome = map marker_name virtual_private_network.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the program of a person controls the virtual private network of the machine";
    outcome = mapAttrs dependency_key virtual_private_network.dependencies;
    expectation = {
      virtual_private_network = "flavors.(flavor).network.virtual_private_network";
    };
  }
]

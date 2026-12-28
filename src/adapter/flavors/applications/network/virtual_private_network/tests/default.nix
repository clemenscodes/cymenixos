{ cymenixos }:
let
  inherit (builtins) attrNames mapAttrs;
  inherit (cymenixos.tree.ports.flavors.applications.network)
    virtual_private_network
    ;
  inherit (cymenixos) filling;
  marker_name = marker: marker.name;
  dependency_key = _: dependency: dependency.port.key;
in
[
  {
    name = "the virtual private network of an account is an option of a flavor";
    outcome = virtual_private_network.adapters.name;
    expectation = "optional";
  }
  {
    name =
      "a change of the adapter of the virtual private network of an account needs an activation"
      + " ";
    outcome = virtual_private_network.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the virtual private network of an account is a role of an account";
    outcome = map marker_name virtual_private_network.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the program of an account controls the virtual private network of the machine";
    outcome = {
      inherit (mapAttrs dependency_key virtual_private_network.dependencies)
        virtual_private_network
        ;
    };
    expectation = {
      virtual_private_network = "flavors.(flavor).network.virtual_private_network";
    };
  }
  {
    name = "the program of the network reads the region, the notifications and the panels";
    outcome = attrNames virtual_private_network.dependencies;
    expectation = [
      "notifications"
      "panels"
      "region"
      "virtual_private_network"
    ];
  }
  {
    name = "the program of the network retains its startup and notifications by default";
    outcome = filling {
      type = virtual_private_network.settings;
      value = { };
    };
    expectation = {
      startup.minimization = null;
      notifications = null;
      region = filling {
        type = cymenixos.region.structures.exception;
        value = { };
      };
    };
  }
]

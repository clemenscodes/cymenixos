{ cymenixos }:
let
  inherit (cymenixos.tree.ports.flavors.applications.network) connections;
  inherit (builtins) attrNames;
  inherit (cymenixos) filling;
  marker_name = marker: marker.name;
in
[
  {
    name = "the connections of a person are an option of a flavor";
    outcome = connections.presence.name;
    expectation = "option";
  }
  {
    name = "a change of the adapter of the connections needs an activation";
    outcome = connections.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the connections are a role of an account";
    outcome = map marker_name connections.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the connections read the region, the notifications and the panels";
    outcome = attrNames connections.dependencies;
    expectation = [
      "notifications"
      "panels"
      "region"
    ];
  }
  {
    name = "the connections keep the notifications and the region of the program by default";
    outcome =
      let
        settings = filling {
          type = connections.settings;
          value = { };
        };
      in
      {
        inherit (settings) notifications;
        inherit (settings.region) presence;
      };
    expectation = {
      notifications = null;
      presence = null;
    };
  }
]

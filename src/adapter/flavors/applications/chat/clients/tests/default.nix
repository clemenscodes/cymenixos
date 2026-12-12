{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors) appearance region session;
  inherit (cymenixos.tree.ports.flavors.applications.chat) clients;
  default_settings = filling {
    type = clients.settings;
    value = { };
  };
in
[
  {
    name = "every client of chat is one of a list of adapters";
    outcome = clients.adapters.name;
    expectation = "list";
  }
  {
    name = "a client of chat is a role of a user";
    outcome = map (marker: marker.name) clients.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor may leave out the clients of chat";
    outcome = clients.presence.name;
    expectation = "option";
  }
  {
    name = "an adapter of a client of chat costs an activation";
    outcome = clients.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a client of chat offers the interface of an application";
    outcome =
      clients.interface == cymenixos.linux.structures.applications.interface;
    expectation = true;
  }
  {
    name = "the command line of a client of chat states no argument and no feature by default";
    outcome = cymenixos.filling {
      type = clients.structures.command_line;
      value = { };
    };
    expectation = {
      arguments = [ ];
      features = {
        activations = [ ];
        deactivations = [ ];
      };
    };
  }
  {
    name = "every client of chat reads the theme, the region, the notifications and the panels";
    outcome = {
      theme =
        clients.dependencies.theme == type.option (type.adapter appearance.theme);
      region = clients.dependencies.region == type.option (type.adapter region);
      notifications =
        clients.dependencies.notifications
        == type.option (type.adapter session.desktop.notifications);
      panels =
        clients.dependencies.panels == type.map (type.adapter session.desktop.panel);
    };
    expectation = {
      theme = true;
      region = true;
      notifications = true;
      panels = true;
    };
  }
  {
    name = "the clients of chat state no exception and no presence of notifications by default";
    outcome = {
      theme = default_settings.appearance.theme.presence;
      region = default_settings.region.presence;
      inherit (default_settings) notifications;
    };
    expectation = {
      theme = null;
      region = null;
      notifications = null;
    };
  }
  {
    name = "the clients of chat decline the theme by its absence";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = clients.settings;
        value.appearance.theme.presence = "absence";
      }
    );
    expectation = [ ];
  }
]

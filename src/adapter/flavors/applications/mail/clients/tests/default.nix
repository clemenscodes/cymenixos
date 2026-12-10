{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.applications.mail) accounts;
  inherit (cymenixos.tree.ports.flavors.appearance) theme;
  inherit (cymenixos.tree.ports.flavors.applications.mail) clients;
  filled_settings = filling {
    type = clients.settings;
    value.appearance.theme.palette.accent = "#ed8796";
  };
in
[
  {
    name = "every client of mail is one of a list of adapters";
    outcome = clients.adapters.name;
    expectation = "list";
  }
  {
    name = "a client of mail is a role of a user";
    outcome = map (marker: marker.name) clients.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor may leave out the clients of mail";
    outcome = clients.presence.name;
    expectation = "option";
  }
  {
    name = "an adapter of a client of mail costs an activation";
    outcome = clients.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "every client of mail reads the collection of the accounts";
    outcome = clients.dependencies.accounts == type.collection accounts;
    expectation = true;
  }
  {
    name = "every client of mail reads the theme where the flavor has one";
    outcome = clients.dependencies.theme == type.option (type.adapter theme);
    expectation = true;
  }
  {
    name = "an exception of the appearance states only what differs";
    outcome = {
      inherit (filled_settings.appearance.theme.palette) accent background;
      inherit (filled_settings.appearance.theme) name;
    };
    expectation = {
      accent = "#ed8796";
      background = null;
      name = null;
    };
  }
]

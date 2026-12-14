{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.applications.mail) accounts;
  inherit (cymenixos.tree.ports.flavors.appearance) theme fonts;
  inherit (cymenixos.tree.ports.flavors) region;
  inherit (cymenixos.tree.ports.flavors.applications.mail) clients;
  inherit (cymenixos.tree.nodes."flavors/applications/mail/clients".adapters)
    thunderbird
    ;
  filled_settings = filling {
    type = clients.settings;
    value.appearance.theme.palette.accent = "#ed8796";
  };
  default_settings = filling {
    type = clients.settings;
    value = { };
  };
  interface_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = clients.interface;
        inherit value;
      }
    );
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
    outcome = clients.adapters.name;
    expectation = "list";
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
    name = "thunderbird reads the fonts of text and code where the flavor has them, not the port";
    outcome = {
      port = clients.dependencies ? fonts;
      text =
        thunderbird.dependencies.fonts.text == type.option (type.adapter fonts.text);
      monospace =
        thunderbird.dependencies.fonts.monospace
        == type.option (type.adapter fonts.monospace);
    };
    expectation = {
      port = false;
      text = true;
      monospace = true;
    };
  }
  {
    name = "every client of mail reads the region where the flavor has one";
    outcome = clients.dependencies.region == type.option (type.adapter region);
    expectation = true;
  }
  {
    name = "the clients of mail name no default client and no exception by default";
    outcome = {
      inherit (default_settings) default_client;
      region = default_settings.region.time_zone;
    };
    expectation = {
      default_client = null;
      region = null;
    };
  }
  {
    name = "a client of mail offers its application and whether it is the default";
    outcome = interface_errors {
      application = {
        command = "thunderbird";
        media_types = [ "x-scheme-handler/mailto" ];
      };
      default_selection = true;
    };
    expectation = [ ];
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

{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors) appearance region;
  inherit (appearance) fonts theme;
  inherit (cymenixos.tree.ports.flavors.applications) browsers;
  firefox = cymenixos.tree.nodes."flavors/applications/browsers".adapters.firefox;
  filled_collection = filling {
    type = browsers.settings;
    value = { };
  };
  filled_settings = filling {
    type = browsers.settings;
    value.appearance.theme.mode = "light_mode";
  };
  regional_settings = filling {
    type = browsers.settings;
    value.region.language.tag = "fr-FR";
  };
in
[
  {
    name = "every browser is one of a list of adapters";
    outcome = browsers.adapters.name;
    expectation = "list";
  }
  {
    name = "a browser is a role of a user";
    outcome = map (marker: marker.name) browsers.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor may leave out the browsers";
    outcome = browsers.adapters.name;
    expectation = "list";
  }
  {
    name = "an adapter of a browser costs an activation";
    outcome = browsers.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the browsers name no default browser by default";
    outcome = filled_collection.default_browser;
    expectation = null;
  }
  {
    name = "a browser offers the interface of an application";
    outcome =
      browsers.interface == cymenixos.applications.structures.tool_interface;
    expectation = true;
  }
  {
    name = "every browser reads the theme and the region where the flavor has them";
    outcome = {
      theme = browsers.dependencies.theme == type.option (type.adapter theme);
      region = browsers.dependencies.region == type.option (type.adapter region);
    };
    expectation = {
      theme = true;
      region = true;
    };
  }
  {
    name = "firefox reads the text, monospace and serif fonts, which the port leaves out";
    outcome = {
      port = browsers.dependencies ? fonts;
      text = firefox.dependencies.fonts.text == type.option (type.adapter fonts.text);
      monospace =
        firefox.dependencies.fonts.monospace
        == type.option (type.adapter fonts.monospace);
      serif =
        firefox.dependencies.fonts.serif == type.option (type.adapter fonts.serif);
    };
    expectation = {
      port = false;
      text = true;
      monospace = true;
      serif = true;
    };
  }
  {
    name = "the browsers state no exception of the region by default";
    outcome = filled_collection.region.language.tag;
    expectation = null;
  }
  {
    name = "an exception of the region states the language tag of a browser";
    outcome = regional_settings.region.language.tag;
    expectation = "fr-FR";
  }
  {
    name = "an exception of the appearance states the mode of the theme of a browser";
    outcome = {
      inherit (filled_settings.appearance.theme) mode name;
    };
    expectation = {
      mode = "light_mode";
      name = null;
    };
  }
]

{ core, platform }:
let
  inherit (core.module_system) filling type;
  inherit (platform.tree.ports.flavors) appearance region;
  inherit (appearance) theme;
  browsers = platform.tree.ports.flavors.applications.browsers;
  filled_collection = filling {
    type = browsers.collection;
    value = { };
  };
  filled_settings = filling {
    type = browsers.settings;
    value.appearance.theme.mode = "light_mode";
  };
in
[
  {
    name = "every browser is an entry";
    outcome = browsers.entry;
    expectation = "browser";
  }
  {
    name = "a browser is a role of a user";
    outcome = map (marker: marker.name) browsers.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor may leave out the browsers";
    outcome = browsers.presence.name;
    expectation = "option";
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
    outcome = browsers.interface == platform.structures.applications.application;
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

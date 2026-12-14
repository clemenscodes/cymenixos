{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (fixture) instance program_names session_variables;
  xdg_open =
    cymenixos.tree.nodes."flavors/applications/associations/opening".adapters.xdg_open;
  stated_value =
    opening:
    instance {
      applications.associations = {
        adapter = "xdg_mime";
        inherit opening;
      };
      key = "associations.opening";
    };
  application_route = stated_value { adapter = "xdg_open"; };
  portal_route = stated_value {
    adapter = "xdg_open";
    route = "portal";
  };
  filled_settings = filling {
    type = xdg_open.settings;
    value = { };
  };
in
[
  {
    name = "a machine with the opening of xdg_open assembles";
    outcome = application_route.errors;
    expectation = [ ];
  }
  {
    name = "xdg_open installs xdg-utils by default";
    outcome = program_names application_route.realization.home;
    expectation = [ "xdg-utils" ];
  }
  {
    name = "xdg_open offers xdg-open of its package as the program that opens";
    outcome = application_route.interface.program;
    expectation = "${filled_settings.package}/bin/xdg-open";
  }
  {
    name = "the interface of xdg_open conforms to the port of the opening";
    outcome = type.errors {
      type = xdg_open.port.interface;
      value = application_route.interface;
    };
    expectation = [ ];
  }
  {
    name = "the route of the application names no variable of the session";
    outcome = session_variables application_route.realization.home;
    expectation = [ ];
  }
  {
    name = "the route of the portal hands every link to the portal";
    outcome = session_variables portal_route.realization.home;
    expectation = [
      {
        name = "NIXOS_XDG_OPEN_USE_PORTAL";
        value = "1";
        separator = null;
      }
    ];
  }
]

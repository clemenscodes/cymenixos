{ core, platform }:
let
  inherit (platform.tree) nodes;
  inherit (builtins) elemAt;
  inherit (core.module_system) type;
  qt = nodes."flavors/appearance/toolkits".adapters.qt;
  contribution =
    dependencies:
    let
      outcome = qt.implementation { inherit dependencies; };
    in
    elemAt outcome.contributions 0;
  home = dependencies: (contribution dependencies).value;
  desktop_home = protocol: home { desktop.display_protocol = protocol; };
  desktopless_home = home { desktop = null; };
  variable_entry = variable: { inherit (variable) name value; };
  variables =
    stated_home: map variable_entry stated_home.session.variables;
  style_variables = [
    {
      name = "QT_QPA_PLATFORMTHEME";
      value = "kvantum";
    }
    {
      name = "QT_STYLE_OVERRIDE";
      value = "kvantum";
    }
    {
      name = "QT_WAYLAND_DISABLE_WINDOWDECORATION";
      value = "1";
    }
    {
      name = "QT_AUTO_SCREEN_SCALE_FACTOR";
      value = "1";
    }
  ];
  platform_variable = value: {
    name = "QT_QPA_PLATFORM";
    inherit value;
  };
  reception_errors =
    let
      desktop_contribution = contribution { desktop.display_protocol = "wayland"; };
    in
    type.errors {
      type = desktop_contribution.receiver.reception.structure;
      inherit (desktop_contribution) value;
    };
  fixture = import ../../../../tests/fixture { inherit core platform; };
  qt_instance = fixture.instance {
    flavor.appearance.toolkits.qt.adapter = "qt";
    scope = "appearance";
    key = "toolkits.qt";
  };
in
[
  {
    name = "qt writes no file and no link, since Kvantum keeps its own theme";
    outcome = {
      files = (desktop_home "wayland").files or [ ];
      links = (desktop_home "wayland").links or [ ];
    };
    expectation = {
      files = [ ];
      links = [ ];
    };
  }
  {
    name = "qt selects the style of kvantum without a desktop and no platform";
    outcome = variables desktopless_home;
    expectation = style_variables;
  }
  {
    name = "qt prefers the protocol of the display of the desktop";
    outcome = {
      wayland = variables (desktop_home "wayland");
      x11 = variables (desktop_home "x11");
    };
    expectation = {
      wayland = [ (platform_variable "wayland;xcb") ] ++ style_variables;
      x11 = [ (platform_variable "xcb") ] ++ style_variables;
    };
  }
  {
    name = "the contribution of qt conforms to the home of its user";
    outcome = reception_errors;
    expectation = [ ];
  }
  {
    name = "a machine with qt as a toolkit of alice and bob assembles";
    outcome = qt_instance.errors;
    expectation = [ ];
  }
]

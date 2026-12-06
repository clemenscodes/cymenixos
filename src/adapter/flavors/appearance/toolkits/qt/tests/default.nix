{ cymenixos, platform, ... }:
let
  inherit (cymenixos) filling type;
  inherit (builtins)
    elemAt
    filter
    head
    ;
  stub_packages = cymenixos.packages // {
    writeText = _: text: text;
  };
  qt = import ../. {
    cymenixos = cymenixos // {
      packages = stub_packages;
    };
  };
  toolkit_node =
    exception:
    filling {
      type = qt.port.settings;
      value.appearance = exception;
    };
  outcome =
    exception: dependencies:
    qt.implementation {
      node = toolkit_node exception;
      inherit dependencies;
    };
  contribution = dependencies: elemAt (outcome { } dependencies).contributions 0;
  home = dependencies: (contribution dependencies).value;
  desktop_home =
    protocol:
    home {
      desktop.display_protocol = protocol;
      icons = null;
    };
  desktopless_home = home {
    desktop = null;
    icons = null;
  };
  icons.name = "Papirus-Dark";
  iconic_dependencies = {
    desktop = null;
    inherit icons;
  };
  entry_path = entry: entry.path;
  settings_text =
    program: stated_home:
    let
      path_presence = file: file.path == ".config/${program}/${program}.conf";
      files = filter path_presence stated_home.files;
    in
    (head files).source;
  exception_home =
    dependencies:
    (elemAt (outcome { icons.name = "Papirus-Light"; } dependencies).contributions
      0
    ).value;
  error_variant = stated_error: stated_error.variant;
  variable_entry = variable: { inherit (variable) name value; };
  variables = stated_home: map variable_entry stated_home.session.variables;
  style_variables = [
    {
      name = "QT_QPA_PLATFORMTHEME";
      value = "qt5ct";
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
      desktop_contribution = contribution {
        desktop.display_protocol = "wayland";
        inherit icons;
      };
    in
    type.errors {
      type = desktop_contribution.receiver.reception.structure;
      inherit (desktop_contribution) value;
    };
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  qt_instance = fixture.instance {
    flavor.appearance.toolkits.qt.adapter = "qt";
    scope = "appearance";
    key = "toolkits.qt";
  };
in
[
  {
    name = "qt writes the settings of qt5ct and qt6ct and links nothing";
    outcome = {
      files = map entry_path (desktop_home "wayland").files;
      links = (desktop_home "wayland").links or [ ];
    };
    expectation = {
      files = [
        ".config/qt5ct/qt5ct.conf"
        ".config/qt6ct/qt6ct.conf"
      ];
      links = [ ];
    };
  }
  {
    name = "qt selects the style of kvantum alone without icons";
    outcome = settings_text "qt6ct" desktopless_home;
    expectation = ''
      [Appearance]
      style=kvantum
    '';
  }
  {
    name = "the settings of qt5ct and qt6ct name the theme of icons";
    outcome = {
      qt5ct = settings_text "qt5ct" (home iconic_dependencies);
      qt6ct = settings_text "qt6ct" (home iconic_dependencies);
    };
    expectation = {
      qt5ct = ''
        [Appearance]
        style=kvantum
        icon_theme=Papirus-Dark
      '';
      qt6ct = ''
        [Appearance]
        style=kvantum
        icon_theme=Papirus-Dark
      '';
    };
  }
  {
    name = "an exception of qt names a theme of icons of its own";
    outcome = settings_text "qt6ct" (exception_home iconic_dependencies);
    expectation = ''
      [Appearance]
      style=kvantum
      icon_theme=Papirus-Light
    '';
  }
  {
    name = "an exception of the icons without icons in the flavor is an error";
    outcome =
      map error_variant
        (outcome { icons.name = "Papirus-Light"; } {
          desktop = null;
          icons = null;
        }).errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "qt selects qt5ct and the style of kvantum without a desktop and no platform";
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

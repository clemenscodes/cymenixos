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
  qt_settings =
    value:
    filling {
      type = qt.settings;
      inherit value;
    };
  kvantum_settings = qt_settings {
    style = "kvantum";
    window_decoration = "absence";
  };
  settled_outcome =
    settings: exception: dependencies:
    qt.implementation {
      node = toolkit_node exception;
      inherit settings;
      dependencies = fontless_dependencies // dependencies;
    };
  fontless_dependencies = {
    theme = null;
    fonts = {
      text = null;
      monospace = null;
    };
  };
  palette = {
    background = "#000000";
    foreground = "#ffffff";
    accent = "#0000ff";
    selection = "#111111";
    surface = "#121212";
    border = "#222222";
    shadow = "#333333";
    subtext = "#444444";
    highlight = "#555555";
    overlay = "#666666";
    states = {
      error = "#ff0000";
      success = "#00ff00";
      warning = "#ffff00";
    };
    terminal = { };
  };
  themed_dependencies = {
    desktop = null;
    icons = null;
    theme = {
      name = "Night";
      mode = "dark_mode";
      inherit palette;
    };
    fonts = {
      text = {
        family = "Iosevka Nerd Font";
        size = 12;
      };
      monospace = null;
    };
  };
  themed_text =
    exception:
    settings_text "qt6ct" (elemAt (outcome exception themed_dependencies).contributions 0)
    .value;
  colors_content =
    stated_palette:
    cymenixos.appearance.palette_text stated_palette (
      builtins.readFile ../foreign_code/colors.conf
    );
  colors_reference =
    stated_palette: exception:
    builtins.replaceStrings [ (colors_content stated_palette) ] [ "@colors@" ] (
      themed_text exception
    );
  monospace_dependencies = {
    desktop = null;
    icons = null;
    fonts = {
      text = null;
      monospace = {
        family = "Iosevka Nerd Font Mono";
        size = 13;
      };
    };
  };
  monospace_text =
    exception:
    settings_text "qt6ct" (elemAt (outcome exception monospace_dependencies).contributions 0)
    .value;
  outcome = settled_outcome kvantum_settings;
  open_home =
    (elemAt
      (settled_outcome (qt_settings { }) { } {
        desktop = null;
        icons = null;
      }).contributions
      0
    ).value;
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
    name = "qt selects the stated style of kvantum alone without icons";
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
    name = "qt selects qt5ct, the stated style and no decoration without a desktop";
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
  {
    name = "qt states no style and keeps the decorations of its programs by default";
    outcome = {
      settings = qt_settings { };
      text = settings_text "qt6ct" open_home;
      variables = variables open_home;
    };
    expectation = {
      settings = {
        style = null;
        window_decoration = null;
      };
      text = ''
        [Appearance]
      '';
      variables = [
        {
          name = "QT_QPA_PLATFORMTHEME";
          value = "qt5ct";
        }
        {
          name = "QT_AUTO_SCREEN_SCALE_FACTOR";
          value = "1";
        }
      ];
    };
  }
  {
    name = "the settings of qt5ct and qt6ct name the monospaced font as fixed";
    outcome = monospace_text { };
    expectation = ''
      [Appearance]
      style=kvantum
      [Fonts]
      fixed="Iosevka Nerd Font Mono,13,-1,5,50,0,0,0,0,0"
    '';
  }
  {
    name = "an exception that declines the monospaced font keeps it out of qt";
    outcome = monospace_text { fonts.monospace.presence = "absence"; };
    expectation = ''
      [Appearance]
      style=kvantum
    '';
  }
  {
    name = "the palette of the theme names the colors of the scheme of qt5ct and qt6ct";
    outcome =
      builtins.match ".*active_colors=#ffffff, #121212, #555555, #111111, .*" (
        colors_content palette
      ) != null;
    expectation = true;
  }
  {
    name = "the color scheme of the theme and the font of text reach the settings of qt";
    outcome = colors_reference palette { };
    expectation = ''
      [Appearance]
      style=kvantum
      custom_palette=true
      color_scheme_path=@colors@
      [Fonts]
      general="Iosevka Nerd Font,12,-1,5,50,0,0,0,0,0"
    '';
  }
  {
    name = "an exception overrides a color of the theme and the size of the font of text";
    outcome = colors_reference (palette // { surface = "#abcdef"; }) {
      theme.palette.surface = "#abcdef";
      fonts.text.size = 9;
    };
    expectation = ''
      [Appearance]
      style=kvantum
      custom_palette=true
      color_scheme_path=@colors@
      [Fonts]
      general="Iosevka Nerd Font,9,-1,5,50,0,0,0,0,0"
    '';
  }
  {
    name = "an exception that declines the theme and the font of text keeps qt as it is";
    outcome = themed_text {
      theme.presence = "absence";
      fonts.text.presence = "absence";
    };
    expectation = ''
      [Appearance]
      style=kvantum
    '';
  }
]

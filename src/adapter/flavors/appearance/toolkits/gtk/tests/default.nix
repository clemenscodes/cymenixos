{
  cymenixos,
  fixture,
  ...
}:
let
  inherit (cymenixos) filling process type;
  inherit (cymenixos.appearance) palette_text;
  inherit (cymenixos.packages) writeText;
  inherit (cymenixos.tree) nodes;
  inherit (builtins)
    attrNames
    elemAt
    filter
    head
    match
    readFile
    ;
  gtk = nodes."flavors/appearance/toolkits".adapters.gtk;
  palette = {
    background = "#000000";
    foreground = "#ffffff";
    accent = "#0000ff";
    selection = "#111111";
    border = "#222222";
    shadow = "#333333";
    subtext = "#444444";
    highlight = "#555555";
    states = {
      error = "#ff0000";
      success = "#00ff00";
      warning = "#ffff00";
    };
  };
  theme = mode: {
    name = "Night";
    inherit mode palette;
  };
  dark_theme = theme "dark_mode";
  light_theme = theme "light_mode";
  cursor = {
    name = "Bibata-Modern-Classic";
    size = 32;
  };
  font = {
    family = "Iosevka Nerd Font";
    size = 12;
  };
  monospace_font = {
    family = "Iosevka Nerd Font Mono";
    size = 13;
  };
  monospace_dependencies = empty_dependencies // {
    fonts = {
      text = null;
      monospace = monospace_font;
    };
  };
  empty_dependencies = {
    theme = null;
    cursor = null;
    icons = null;
    fonts = {
      text = null;
      monospace = null;
    };
    desktop = null;
    message_bus.session.private_bus = private_bus;
  };
  private_bus = process.invocation "/bus/bin/private-session-bus" [ ];
  toolkit_node = filling {
    type = gtk.port.settings;
    value = { };
  };
  adapter_settings =
    value:
    filling {
      type = gtk.settings;
      inherit value;
    };
  themed_realization =
    settings_value: dependencies:
    let
      outcome = gtk.implementation {
        node = toolkit_node;
        settings = adapter_settings settings_value;
        inherit dependencies;
        entries.user = "alice";
      };
    in
    head outcome.interface.realization.home;
  home = themed_realization { };
  channel_errors =
    dependencies:
    type.errors {
      type = cymenixos.linux.structures.channels.home;
      value = home dependencies;
    };
  entry_path = entry: entry.path;
  invocation_program = invocation: invocation.program;
  variable_value = variable: variable.value;
  file_paths = dependencies: map entry_path (home dependencies).files;
  link_paths = dependencies: map entry_path ((home dependencies).links or [ ]);
  activation_programs =
    dependencies: map invocation_program (home dependencies).activation;
  variable_values =
    dependencies: map variable_value (home dependencies).session.variables;
  file_source =
    settings_path: stated_home:
    let
      path_presence = file: file.path == settings_path;
      files = filter path_presence stated_home.files;
    in
    (head files).source;
  text_source = name: text: "${writeText name text}";
  settings_source =
    dependencies: file_source ".config/gtk-3.0/settings.ini" (home dependencies);
  second_version_source =
    dependencies: file_source ".config/gtk-2.0/settings.ini" (home dependencies);
  exception_outcome =
    { dependencies, exception }:
    gtk.implementation {
      node = filling {
        type = gtk.port.settings;
        value.appearance = exception;
      };
      settings = adapter_settings { };
      inherit dependencies;
      entries.user = "alice";
    };
  settings_source_with_exception =
    arguments:
    let
      stated_home = head (exception_outcome arguments).interface.realization.home;
    in
    file_source ".config/gtk-3.0/settings.ini" stated_home;
  error_variant = stated_error: stated_error.variant;
  interface_arguments =
    dependencies:
    let
      inherit (head (home dependencies).activation) arguments;
      argument_text = position: (elemAt arguments position).text;
    in
    map argument_text [
      3
      4
    ];
  icons.name = "Papirus-Dark";
  settings_source_widget =
    settings_value: dependencies:
    file_source ".config/gtk-3.0/settings.ini" (
      themed_realization settings_value dependencies
    );
  interface_values =
    dependencies:
    let
      interface_invocation = head (home dependencies).activation;
      arguments = map (argument: argument.text) interface_invocation.arguments;
      value_count = builtins.length arguments - 3;
    in
    builtins.genList (position: elemAt arguments (position + 3)) value_count;
  every_value = {
    theme = dark_theme;
    inherit cursor icons;
    fonts = {
      text = font;
      monospace = null;
    };
    desktop.display_protocol = "wayland";
    message_bus.session.private_bus = private_bus;
  };
  style_text = palette_text palette (readFile ../foreign_code/gtk.css);
  style_color = name: match ".*@define-color ${name} ([^;]*);.*" style_text;
  dark_style_source = file_source ".config/gtk-4.0/gtk.css" (
    home (empty_dependencies // { theme = dark_theme; })
  );
  gtk_flavor = {
    appearance = {
      toolkits.gtk.adapter = "gtk";
      fonts.text = {
        adapter = "iosevka_nerd_font";
        size = 12;
      };
    };
    services.message_bus.adapter = "dbus";
  };
  larger_text.appearance.fonts.text.size = 14;
  gtk_instance =
    arguments:
    fixture.instance (
      {
        flavor = gtk_flavor;
        scope = "appearance";
        key = "toolkits.gtk";
      }
      // arguments
    );
  font_value =
    user:
    let
      stated_instance = gtk_instance {
        alice = larger_text;
        inherit user;
      };
      stated_home = head stated_instance.realization.home;
    in
    (elemAt (head stated_home.activation).arguments 4).text;
in
[
  {
    name = "gtk writes only its settings without a theme";
    outcome = file_paths empty_dependencies;
    expectation = [
      ".config/gtk-2.0/settings.ini"
      ".config/gtk-3.0/settings.ini"
      ".config/gtk-4.0/settings.ini"
    ];
  }
  {
    name = "gtk links nothing and runs no invocation without a value";
    outcome = {
      links = link_paths empty_dependencies;
      activation = activation_programs empty_dependencies;
    };
    expectation = {
      links = [ ];
      activation = [ ];
    };
  }
  {
    name = "gtk names the settings of GTK 2 alone without a desktop";
    outcome = variable_values empty_dependencies;
    expectation = [ "/home/alice/.config/gtk-2.0/settings.ini" ];
  }
  {
    name = "gtk prefers the protocol of the display of the desktop";
    outcome = {
      wayland = variable_values (
        empty_dependencies // { desktop.display_protocol = "wayland"; }
      );
      x11 = variable_values (
        empty_dependencies // { desktop.display_protocol = "x11"; }
      );
    };
    expectation = {
      wayland = [
        "/home/alice/.config/gtk-2.0/settings.ini"
        "wayland,x11,*"
      ];
      x11 = [
        "/home/alice/.config/gtk-2.0/settings.ini"
        "x11"
      ];
    };
  }
  {
    name = "a theme adds the style of GTK 3 and 4 built from its palette";
    outcome = file_paths (empty_dependencies // { theme = dark_theme; });
    expectation = [
      ".config/gtk-2.0/settings.ini"
      ".config/gtk-3.0/settings.ini"
      ".config/gtk-4.0/settings.ini"
      ".config/gtk-3.0/gtk.css"
      ".config/gtk-4.0/gtk.css"
    ];
  }
  {
    name = "the style of gtk names the colors of the palette";
    outcome = {
      source = dark_style_source;
      colors = map style_color [
        "window_bg_color"
        "accent_bg_color"
        "error_color"
      ];
    };
    expectation = {
      source = text_source "gtk.css" style_text;
      colors = [
        [ "#000000" ]
        [ "#0000ff" ]
        [ "#ff0000" ]
      ];
    };
  }
  {
    name = "a widget theme of gtk is named by every settings file and dconf and joins the programs";
    outcome =
      let
        widget_package = writeText "colloid" "";
        themed_home = themed_realization {
          widget_theme = {
            names.light_mode = "Colloid-Dark-Catppuccin";
            packages = [ widget_package ];
          };
        } empty_dependencies;
        interface_invocation = head themed_home.activation;
        argument_text = position: (elemAt interface_invocation.arguments position).text;
      in
      {
        settings = file_source ".config/gtk-3.0/settings.ini" themed_home;
        second_version = file_source ".config/gtk-2.0/settings.ini" themed_home;
        interface = map argument_text [
          3
          4
        ];
        package = builtins.elem widget_package themed_home.programs;
      };
    expectation = {
      settings = text_source "settings.ini" ''
        [Settings]
        gtk-theme-name=Colloid-Dark-Catppuccin
      '';
      second_version = text_source "gtkrc-2.0" ''
        gtk-theme-name = "Colloid-Dark-Catppuccin"
      '';
      interface = [
        "gtk-theme"
        "'Colloid-Dark-Catppuccin'"
      ];
      package = true;
    };
  }
  {
    name = "every stated value of gtk is written in one invocation on one bus";
    outcome = activation_programs every_value;
    expectation = [ "/bus/bin/private-session-bus" ];
  }
  {
    name = "gtk writes into dconf inside the private bus of the message bus, which starts dconf";
    outcome =
      let
        invocation = head (home every_value).activation;
        argument_text = position: (elemAt invocation.arguments position).text;
      in
      {
        inherit (invocation) program;
        package = argument_text 0;
        separator = argument_text 1;
        writer = match ".*/bin/(dconf-interface-writer)" (argument_text 2);
      };
    expectation = {
      program = "/bus/bin/private-session-bus";
      package = "${cymenixos.packages.dconf}";
      separator = "--";
      writer = [ "dconf-interface-writer" ];
    };
  }
  {
    name = "gtk writes nothing into dconf in a flavor without a message bus";
    outcome = activation_programs (every_value // { message_bus = null; });
    expectation = [ ];
  }
  {
    name = "the settings of gtk name every stated value";
    outcome = settings_source every_value;
    expectation = text_source "settings.ini" ''
      [Settings]
      gtk-application-prefer-dark-theme=1
      gtk-cursor-theme-name=Bibata-Modern-Classic
      gtk-cursor-theme-size=32
      gtk-icon-theme-name=Papirus-Dark
      gtk-font-name=Iosevka Nerd Font 12
    '';
  }
  {
    name = "the settings of GTK 2 name the theme of icons in quotes";
    outcome = second_version_source (empty_dependencies // { inherit icons; });
    expectation = text_source "gtkrc-2.0" ''
      gtk-icon-theme-name = "Papirus-Dark"
    '';
  }
  {
    name = "the interface of dconf names the theme of icons";
    outcome = interface_arguments (empty_dependencies // { inherit icons; });
    expectation = [
      "icon-theme"
      "'Papirus-Dark'"
    ];
  }
  {
    name = "an exception of gtk names a theme of icons of its own";
    outcome = settings_source_with_exception {
      dependencies = empty_dependencies // {
        inherit icons;
      };
      exception.icons.name = "Papirus-Light";
    };
    expectation = text_source "settings.ini" ''
      [Settings]
      gtk-icon-theme-name=Papirus-Light
    '';
  }
  {
    name = "an exception of the icons without icons in the flavor is an error";
    outcome =
      map error_variant
        (exception_outcome {
          dependencies = empty_dependencies;
          exception.icons.name = "Papirus-Light";
        }).errors;
    expectation = [ "concern_absence" ];
  }
  {
    name = "a light theme makes gtk prefer no dark theme";
    outcome = settings_source (empty_dependencies // { theme = light_theme; });
    expectation = text_source "settings.ini" ''
      [Settings]
      gtk-application-prefer-dark-theme=0
    '';
  }
  {
    name = "the realization of gtk in the channel home conforms to the home of its user";
    outcome = channel_errors every_value;
    expectation = [ ];
  }
  {
    name = "a machine with gtk as a toolkit of alice and bob assembles";
    outcome = (gtk_instance { }).errors;
    expectation = [ ];
  }
  {
    name = "gtk reads the font of text of its own user";
    outcome = {
      alice = font_value "alice";
      bob = font_value "bob";
    };
    expectation = {
      alice = "'Iosevka Nerd Font 14'";
      bob = "'Iosevka Nerd Font 12'";
    };
  }
  {
    name = "gtk without a theme leaves the dark theme to GTK itself";
    outcome = settings_source empty_dependencies;
    expectation = text_source "settings.ini" ''
      [Settings]
    '';
  }
  {
    name = "the interface of dconf names the monospaced font";
    outcome = interface_arguments monospace_dependencies;
    expectation = [
      "monospace-font-name"
      "'Iosevka Nerd Font Mono 13'"
    ];
  }
  {
    name = "an exception that declines the monospaced font retains it out of dconf";
    outcome =
      (head
        (exception_outcome {
          dependencies = monospace_dependencies;
          exception.fonts.monospace = null;
        }).interface.realization.home
      ).activation;
    expectation = [ ];
  }
  {
    name = "the mode of the theme picks the name of the widget theme";
    outcome =
      let
        widget_theme.names = {
          dark_mode = "Colloid-Dark";
          light_mode = "Colloid-Light";
        };
        widget_settings =
          stated_theme:
          file_source ".config/gtk-3.0/settings.ini" (
            themed_realization {
              inherit widget_theme;
            } (empty_dependencies // { theme = stated_theme; })
          );
      in
      map widget_settings [
        dark_theme
        light_theme
      ];
    expectation = [
      (text_source "settings.ini" ''
        [Settings]
        gtk-application-prefer-dark-theme=1
        gtk-theme-name=Colloid-Dark
      '')
      (text_source "settings.ini" ''
        [Settings]
        gtk-application-prefer-dark-theme=0
        gtk-theme-name=Colloid-Light
      '')
    ];
  }
  {
    name = "a widget theme without a name for the mode of the theme names none";
    outcome = settings_source_widget {
      widget_theme.names.light_mode = "Colloid-Light";
    } (empty_dependencies // { theme = dark_theme; });
    expectation = text_source "settings.ini" ''
      [Settings]
      gtk-application-prefer-dark-theme=1
    '';
  }
  {
    name = "the accent of GNOME nearest to the accent of the palette reaches dconf";
    outcome = interface_values (empty_dependencies // { theme = dark_theme; });
    expectation = [
      "color-scheme"
      "'prefer-dark'"
      "accent-color"
      "'blue'"
    ];
  }
  {
    name = "an accent of the palette GNOME does not name reaches dconf as the nearest accent";
    outcome = interface_values (
      empty_dependencies
      // {
        theme = dark_theme // {
          palette = palette // {
            accent = "#cba6f7";
          };
        };
      }
    );
    expectation = [
      "color-scheme"
      "'prefer-dark'"
      "accent-color"
      "'pink'"
    ];
  }
  {
    name = "gtk offers its backend of the portals in the channel portals";
    outcome =
      let
        outcome = gtk.implementation {
          node = toolkit_node;
          settings = adapter_settings { };
          dependencies = empty_dependencies;
          entries.user = "alice";
        };
        inherit (outcome.interface) realization;
        portal_realization = head realization.portals;
        backend = head portal_realization.backends;
      in
      {
        channels = attrNames realization;
        inherit (backend) name;
        package = backend.package.pname;
      };
    expectation = {
      channels = [
        "home"
        "portals"
      ];
      name = "gtk";
      package = "xdg-desktop-portal-gtk";
    };
  }
  {
    name = "gtk without a backend of the portals offers none";
    outcome =
      (head
        (gtk.implementation {
          node = toolkit_node;
          settings = adapter_settings { portal = null; };
          dependencies = empty_dependencies;
          entries.user = "alice";
        }).interface.realization.portals
      ).backends;
    expectation = [ ];
  }
]

{ cymenixos, platform, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.appearance) palette_text;
  inherit (cymenixos.packages) writeText;
  inherit (cymenixos.tree) nodes;
  inherit (builtins)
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
  empty_dependencies = {
    theme = null;
    cursor = null;
    icons = null;
    fonts.text = null;
    desktop = null;
  };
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
  themed_contribution =
    settings_value: dependencies:
    let
      outcome = gtk.implementation {
        node = toolkit_node;
        settings = adapter_settings settings_value;
        inherit dependencies;
        entries.user = "alice";
      };
    in
    elemAt outcome.contributions 0;
  contribution = themed_contribution { };
  home = dependencies: (contribution dependencies).value;
  reception_errors =
    dependencies:
    let
      home_contribution = contribution dependencies;
    in
    type.errors {
      type = home_contribution.receiver.reception.structure;
      inherit (home_contribution) value;
    };
  entry_path = entry: entry.path;
  step_name = step: step.name;
  variable_value = variable: variable.value;
  file_paths = dependencies: map entry_path (home dependencies).files;
  link_paths = dependencies: map entry_path ((home dependencies).links or [ ]);
  step_names = dependencies: map step_name (home dependencies).activation.steps;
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
      stated_contribution = elemAt (exception_outcome arguments).contributions 0;
    in
    file_source ".config/gtk-3.0/settings.ini" stated_contribution.value;
  error_variant = stated_error: stated_error.variant;
  interface_arguments =
    dependencies:
    let
      interface_step = head (home dependencies).activation.steps;
      inherit (interface_step.invocation) arguments;
      argument_text = position: (elemAt arguments position).text;
    in
    map argument_text [
      5
      6
    ];
  icons.name = "Papirus-Dark";
  every_value = {
    theme = dark_theme;
    inherit cursor icons;
    fonts.text = font;
    desktop.display_protocol = "wayland";
  };
  style_text = palette_text palette (readFile ../foreign_code/gtk.css);
  style_color = name: match ".*@define-color ${name} ([^;]*);.*" style_text;
  dark_style_source = file_source ".config/gtk-4.0/gtk.css" (
    home (empty_dependencies // { theme = dark_theme; })
  );
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  gtk_flavor.appearance = {
    toolkits.gtk.adapter = "gtk";
    fonts.text = {
      adapter = "iosevka_nerd_font";
      size = 12;
    };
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
  font_step_presence = step: step.name == "gtk_interface";
  font_value =
    user:
    let
      stated_instance = gtk_instance {
        alice = larger_text;
        inherit user;
      };
      inherit (stated_instance) records;
      stated_home = fixture.receiver_work "preferences.(user)" records;
      font_steps = filter font_step_presence stated_home.activation.steps;
    in
    (elemAt (head font_steps).invocation.arguments 6).text;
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
    name = "gtk links nothing and runs no step without a value";
    outcome = {
      links = link_paths empty_dependencies;
      steps = step_names empty_dependencies;
    };
    expectation = {
      links = [ ];
      steps = [ ];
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
        themed_home =
          (themed_contribution {
            widget_theme = {
              name = "Colloid-Dark-Catppuccin";
              package = widget_package;
            };
          } empty_dependencies).value;
        interface_step = head themed_home.activation.steps;
        argument_text =
          position: (elemAt interface_step.invocation.arguments position).text;
      in
      {
        settings = file_source ".config/gtk-3.0/settings.ini" themed_home;
        second_version = file_source ".config/gtk-2.0/settings.ini" themed_home;
        interface = map argument_text [
          5
          6
        ];
        package = builtins.elem widget_package themed_home.programs;
      };
    expectation = {
      settings = text_source "settings.ini" ''
        [Settings]
        gtk-application-prefer-dark-theme=1
        gtk-theme-name=Colloid-Dark-Catppuccin
      '';
      second_version = text_source "gtkrc-2.0" ''
        gtk-theme-name = "Colloid-Dark-Catppuccin"
        gtk-application-prefer-dark-theme=1
      '';
      interface = [
        "gtk-theme"
        "'Colloid-Dark-Catppuccin'"
      ];
      package = true;
    };
  }
  {
    name = "every stated value of gtk is written in one step on one bus";
    outcome = step_names every_value;
    expectation = [ "gtk_interface" ];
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
      gtk-application-prefer-dark-theme=1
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
      gtk-application-prefer-dark-theme=1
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
    name = "the contribution of gtk conforms to the home of its user";
    outcome = reception_errors every_value;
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
]

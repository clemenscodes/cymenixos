{ core, platform }:
let
  inherit (platform.tree) nodes;
  inherit (builtins)
    elemAt
    filter
    head
    match
    readFile
    ;
  inherit (core.module_system) filling type;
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
    font = null;
    desktop = null;
  };
  toolkit_node = filling {
    type = gtk.port.settings;
    value = { };
  };
  contribution =
    dependencies:
    let
      outcome = gtk.implementation {
        node = toolkit_node;
        inherit dependencies;
        entries.user = "alice";
      };
    in
    elemAt outcome.contributions 0;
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
  settings_text =
    dependencies:
    let
      settings_path = ".config/gtk-3.0/settings.ini";
      path_presence = file: file.path == settings_path;
      files = filter path_presence (home dependencies).files;
    in
    readFile (head files).source;
  every_value = {
    theme = dark_theme;
    inherit cursor font;
    desktop.display_protocol = "wayland";
  };
  dark_style_color =
    name: style_color name (empty_dependencies // { theme = dark_theme; });
  style_color =
    name: dependencies:
    let
      path_presence = file: file.path == ".config/gtk-4.0/gtk.css";
      files = filter path_presence (home dependencies).files;
    in
    match ".*@define-color ${name} ([^;]*);.*" (readFile (head files).source);
  fixture = import ../../../../tests/fixture { inherit core platform; };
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
  font_step_presence = step: step.name == "gtk_font_name";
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
    (elemAt (head font_steps).invocation.arguments 4).text;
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
    outcome = map dark_style_color [
      "window_bg_color"
      "accent_bg_color"
      "error_color"
    ];
    expectation = [
      [ "#000000" ]
      [ "#0000ff" ]
      [ "#ff0000" ]
    ];
  }
  {
    name = "every stated value adds a step of its own to gtk";
    outcome = step_names every_value;
    expectation = [
      "gtk_font_name"
      "gtk_cursor_theme"
      "gtk_color_scheme"
      "gtk_cursor_size"
    ];
  }
  {
    name = "the settings of gtk name every stated value";
    outcome = settings_text every_value;
    expectation = ''
      [Settings]
      gtk-application-prefer-dark-theme=1
      gtk-cursor-theme-name=Bibata-Modern-Classic
      gtk-cursor-theme-size=32
      gtk-font-name=Iosevka Nerd Font 12
    '';
  }
  {
    name = "a light theme makes gtk prefer no dark theme";
    outcome = settings_text (empty_dependencies // { theme = light_theme; });
    expectation = ''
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

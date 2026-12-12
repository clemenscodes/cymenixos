{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    elemAt
    filter
    genList
    head
    length
    match
    readFile
    replaceStrings
    ;
  inherit (cymenixos.appearance) palette_text;
  inherit (cymenixos.packages) lib writeText;
  inherit (lib) recursiveUpdate take;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  kitty = cymenixos.tree.nodes."flavors/applications/terminal".adapters.kitty;
  terminal_path = "preferences.alice.flavors.console.applications.terminal.adapters.kitty";
  appearance_machine =
    appearance: socket: preferences:
    fixture.machine {
      applications.terminal = {
        adapter = [ "kitty" ];
        adapters.kitty.remote_control.socket = socket;
      };
      flavor = { inherit appearance; };
      alice = preferences.alice or { };
    };
  machine = appearance_machine { };
  font_appearance = size: {
    fonts.monospace = {
      adapter = "iosevka_nerd_font";
      inherit size;
    };
  };
  theme_appearance.theme.adapter = "catppuccin";
  theme_machine = appearance_machine theme_appearance "unix:/tmp/kitty" { };
  macchiato_colors = {
    foreground = "#cad3f5";
    background = "#24273a";
    selection_foreground = "#24273a";
    selection_background = "#f4dbd6";
    cursor = "#f4dbd6";
    cursor_text_color = "#24273a";
    url_color = "#f4dbd6";
    active_border_color = "#b7bdf8";
    inactive_border_color = "#6e738d";
    bell_border_color = "#eed49f";
    wayland_titlebar_color = "system";
    macos_titlebar_color = "system";
    active_tab_foreground = "#181926";
    active_tab_background = "#c6a0f6";
    inactive_tab_foreground = "#cad3f5";
    inactive_tab_background = "#1e2030";
    tab_bar_background = "#181926";
    mark1_foreground = "#24273a";
    color0 = "#494d64";
    color8 = "#5b6078";
    color1 = "#ed8796";
    color9 = "#ed8796";
    color2 = "#a6da95";
    color10 = "#a6da95";
    color3 = "#eed49f";
    color11 = "#eed49f";
    color4 = "#8aadf4";
    color12 = "#8aadf4";
    color5 = "#f5bde6";
    color13 = "#f5bde6";
    color6 = "#8bd5ca";
    color14 = "#8bd5ca";
    color7 = "#b8c0e0";
    color15 = "#a5adcb";
  };
  flavor_machine = machine "unix:/tmp/kitty" { };
  terminal_contributions =
    assembled_machine: assembled_machine.outcome.contributions.${terminal_path};
  field_values =
    path: contribution.values path (terminal_contributions flavor_machine);
  inherit (fixture) program_name;
  configuration_source =
    assembled_machine:
    let
      files = contribution.values [ "files" ] (
        terminal_contributions assembled_machine
      );
    in
    (head files).source;
  template = readFile ../foreign_code/kitty.conf;
  colors_template = readFile ../foreign_code/colors.conf;
  mark_template = readFile ../foreign_code/mark.conf;
  mark_lines =
    marks:
    let
      kitty_marks = take 3 marks;
      mark_line =
        index:
        replaceStrings
          [ "@index@" "@mark@" ]
          [
            (toString (index + 1))
            (elemAt kitty_marks index)
          ]
          mark_template;
    in
    concatStringsSep "" (genList mark_line (length kitty_marks));
  colors_text =
    palette:
    palette_text palette (
      replaceStrings [ "@marks@" ] [ (mark_lines palette.terminal.marks) ]
        colors_template
    );
  remote_control_lines =
    socket:
    if socket == null then
      ""
    else
      ''
        allow_remote_control socket-only
        listen_on ${socket}
      '';
  font_lines = font: ''
    font_family ${font.family}
    font_size ${toString font.size}

  '';
  configuration_text =
    {
      font ? null,
      palette ? null,
      socket ? "unix:/tmp/kitty",
      options ? "",
    }:
    replaceStrings
      [ "@fonts@" "@theme@" "@remote_control@" "@options@" "@shell@" ]
      [
        (if font == null then "" else font_lines font)
        (if palette == null then "" else colors_text palette)
        (remote_control_lines socket)
        options
        "."
      ]
      template;
  symbols_source =
    node_value:
    fixture.file_source ".config/kitty/kitty.conf" (
      fixture.implementation_values (
        kitty.implementation {
          node = filling {
            type = kitty.port.settings;
            value = node_value;
          };
          settings = filling {
            type = kitty.settings;
            value = { };
          };
          entries.adapter = "kitty";
          dependencies = {
            theme = null;
            fonts = {
              monospace = null;
              symbols.family = "Noto Color Emoji";
            };
          };
        }
      )
    );
  symbols_text =
    fonts:
    replaceStrings
      [ "@fonts@" "@theme@" "@remote_control@" "@options@" "@shell@" ]
      [
        fonts
        ""
        (remote_control_lines null)
        ""
        "."
      ]
      template;
  symbols_file = fonts: "${writeText "kitty.conf" (symbols_text fonts)}";
  declared_machine = fixture.machine {
    applications.terminal = {
      adapter = [ "kitty" ];
      bell.audio = "absence";
      confirmation.closing = "absence";
      scrollback.lines = 10000;
      adapters.kitty = {
        configuration.reload = "absence";
        background.opacity.adjustment = "presence";
        aliases.kssh = "kitten ssh";
      };
    };
  };
  plain_machine = fixture.machine {
    applications.terminal.adapter = [ "kitty" ];
  };
  declared_text = configuration_text {
    socket = null;
    options = ''
      auto_reload_config -1
      confirm_os_window_close 0
      dynamic_background_opacity yes
      enable_audio_bell no
      scrollback_lines 10000
    '';
  };
  declared_shell_work = head (
    filter alias_presence (terminal_contributions declared_machine)
  );
  catppuccin =
    cymenixos.tree.nodes."flavors/appearance/theme".adapters.catppuccin;
  catppuccin_settings = filling {
    type = catppuccin.settings;
    value = { };
  };
  catppuccin_palette =
    (catppuccin.implementation {
      node.shape.corner_radius = null;
      settings = catppuccin_settings;
    }).interface.palette;
  theme_text = configuration_text { palette = catppuccin_palette; };
  monospace_font = size: {
    family = "Iosevka Nerd Font Mono";
    inherit size;
  };
  setting_value =
    name: text: fixture.second_capture (match "(.*\n)?${name} ([^\n]*)\n.*" text);
  appearance_values =
    names: assembled_machine: text:
    let
      value = name: setting_value name text;
    in
    {
      source = configuration_source assembled_machine;
      values = map value names;
    };
  expected_values = text: values: {
    source = "${writeText "kitty.conf" text}";
    inherit values;
  };
  exception_text = configuration_text {
    palette = recursiveUpdate catppuccin_palette {
      terminal.regular_colors.blue = "#0000ff";
    };
  };
  larger_font_text = configuration_text { font = monospace_font 14; };
  family_text = configuration_text {
    font = {
      family = "Iosevka Nerd Font";
      size = 12;
    };
  };
  font_names = [
    "font_family"
    "font_size"
  ];
  alice_socket.alice.applications.terminal.adapters.kitty.remote_control = {
    socket = "unix:/tmp/alice";
  };
  filled_settings = filling {
    type = kitty.settings;
    value = { };
  };
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = kitty.settings;
        inherit value;
      }
    );
  alias_presence = work: work ? aliases;
  shell_work = head (
    filter alias_presence (terminal_contributions flavor_machine)
  );
  home_files = map (file: {
    inherit (file) path mode;
  }) (field_values [ "files" ]);
in
[
  {
    name = "the machine of kitty for alice assembles without errors";
    outcome = map cymenixos.error.description flavor_machine.errors;
    expectation = [ ];
  }
  {
    name = "kitty is the terminal of alice in her flavor";
    outcome = flavor_machine.outcome.interfaces.${terminal_path};
    expectation.default = false;
    expectation.application = {
      command = "kitty";
      desktop_entry = "kitty.desktop";
      window_class = "kitty";
      media_types = [ ];
    };
  }
  {
    name = "kitty places its configuration in the home of alice as her file";
    outcome = home_files;
    expectation = [
      {
        path = ".config/kitty/kitty.conf";
        mode = "0644";
      }
    ];
  }
  {
    name = "kitty brings its program to the profile of alice";
    outcome = map program_name (field_values [ "programs" ]);
    expectation = [ "kitty" ];
  }
  {
    name = "kitty gives her shell its zsh integration and no alias by default";
    outcome = {
      inherit (shell_work) aliases;
      shells = attrNames shell_work.initialization.body;
    };
    expectation = {
      aliases = { };
      shells = [ "zsh" ];
    };
  }
  {
    name = "kitty gives her shell every declared alias";
    outcome = declared_shell_work.aliases;
    expectation.kssh = "kitten ssh";
  }
  {
    name = "kitty writes no line of remote control or of the options of the node by default";
    outcome = configuration_source plain_machine;
    expectation = "${writeText "kitty.conf" (configuration_text {
      socket = null;
    })}";
  }
  {
    name = "kitty writes the declared bell, confirmation, scrollback, reload and opacity";
    outcome = configuration_source declared_machine;
    expectation = "${writeText "kitty.conf" declared_text}";
  }
  {
    name = "kitty allows no remote control and starts the login shell by default";
    outcome = {
      inherit (filled_settings) remote_control shell;
    };
    expectation = {
      remote_control = null;
      shell = ".";
    };
  }
  {
    name = "the package of kitty is a derivation, never a text";
    outcome = settings_errors { package = "kitty"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the socket of the entry of alice wins over that of the flavor";
    outcome =
      appearance_values [ "listen_on" ] (machine "unix:/tmp/kitty" alice_socket)
        (configuration_text {
          socket = "unix:/tmp/alice";
        });
    expectation = expected_values (configuration_text {
      socket = "unix:/tmp/alice";
    }) [ "unix:/tmp/alice" ];
  }
  {
    name = "kitty listens on the socket of its remote control";
    outcome = appearance_values [ "listen_on" ] flavor_machine (
      configuration_text { }
    );
    expectation = expected_values (configuration_text { }) [ "unix:/tmp/kitty" ];
  }
  {
    name = "kitty states no font and no color without an appearance";
    outcome = appearance_values (font_names ++ [ "background" ]) flavor_machine (
      configuration_text { }
    );
    expectation = expected_values (configuration_text { }) [
      null
      null
      null
    ];
  }
  {
    name = "the monospace font of the appearance is the font of kitty with its size";
    outcome =
      appearance_values font_names
        (appearance_machine (font_appearance 12) "unix:/tmp/kitty" { })
        (configuration_text {
          font = monospace_font 12;
        });
    expectation =
      expected_values (configuration_text { font = monospace_font 12; })
        [
          "Iosevka Nerd Font Mono"
          "12"
        ];
  }
  {
    name = "the palette of the theme colors kitty";
    outcome = appearance_values [
      "foreground"
      "background"
      "color1"
      "url_color"
    ] (appearance_machine theme_appearance "unix:/tmp/kitty" { }) theme_text;
    expectation = expected_values theme_text [
      "#cad3f5"
      "#24273a"
      "#ed8796"
      "#f4dbd6"
    ];
  }
  {
    name = "catppuccin macchiato colors kitty as its theme of catppuccin does";
    outcome =
      appearance_values (attrNames macchiato_colors) theme_machine
        theme_text;
    expectation = expected_values theme_text (attrValues macchiato_colors);
  }
  {
    name = "kitty colors one mark of its own for every mark of the theme";
    outcome = appearance_values [
      "mark1_background"
      "mark2_background"
      "mark3_background"
      "mark4_background"
    ] theme_machine theme_text;
    expectation = expected_values theme_text [
      "#b7bdf8"
      "#c6a0f6"
      "#7dc4e4"
      null
    ];
  }
  {
    name = "the exception of the terminal of alice binds a color of its own";
    outcome = appearance_values [ "color4" ] (appearance_machine theme_appearance
      "unix:/tmp/kitty"
      {
        alice.applications.terminal.appearance.theme.palette = {
          terminal.regular_colors.blue = "#0000ff";
        };
      }
    ) exception_text;
    expectation = expected_values exception_text [ "#0000ff" ];
  }
  {
    name = "the exception of the terminal of alice binds its monospace font";
    outcome = appearance_values [ "font_size" ] (appearance_machine
      (font_appearance 12)
      "unix:/tmp/kitty"
      {
        alice.applications.terminal.appearance.fonts.monospace.size = 14;
      }
    ) larger_font_text;
    expectation = expected_values larger_font_text [ "14" ];
  }
  {
    name = "the exception of the terminal of alice binds a family of its own";
    outcome = appearance_values [ "font_family" ] (appearance_machine
      (font_appearance 12)
      "unix:/tmp/kitty"
      {
        alice.applications.terminal.appearance.fonts.monospace.family =
          "Iosevka Nerd Font";
      }
    ) family_text;
    expectation = expected_values family_text [ "Iosevka Nerd Font" ];
  }
  {
    name = "the font the entry of alice states wins over that of the flavor";
    outcome = appearance_values [ "font_size" ] (appearance_machine
      (font_appearance 12)
      "unix:/tmp/kitty"
      {
        alice.appearance.fonts.monospace.size = 14;
      }
    ) larger_font_text;
    expectation = expected_values larger_font_text [ "14" ];
  }
  {
    name = "the symbols font of the appearance draws the pictographs of kitty";
    outcome = symbols_source { };
    expectation = symbols_file ''
      symbol_map U+1F300-U+1FAFF Noto Color Emoji

    '';
  }
  {
    name = "kitty keeps the pictographs of its font where the node declines the symbols font";
    outcome = symbols_source { appearance.fonts.symbols.presence = "absence"; };
    expectation = symbols_file "";
  }
]

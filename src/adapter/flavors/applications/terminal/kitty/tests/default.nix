{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins)
    attrNames
    attrValues
    filter
    head
    match
    readFile
    ;
  fixture = import ../../../../tests/fixture { inherit cymenixos platform; };
  kitty = cymenixos.tree.nodes."flavors/applications/terminal".adapters.kitty;
  terminal_path = "preferences.alice.flavors.console.applications.terminal";
  appearance_machine =
    appearance: socket: preferences:
    fixture.machine {
      applications.terminal = {
        adapter = "kitty";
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
  setting_line =
    name: assembled_machine:
    match "(.*\n)?${name} ([^\n]*)\n.*" (
      readFile (configuration_source assembled_machine)
    );
  setting_value =
    name: assembled_machine:
    fixture.second_capture (setting_line name assembled_machine);
  appearance_values =
    names: assembled_machine:
    let
      value = name: setting_value name assembled_machine;
    in
    map value names;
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
    expectation.application = {
      command = "kitty";
      desktop_entry = "kitty.desktop";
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
    name = "kitty gives her shell the alias kssh and its zsh integration";
    outcome = {
      inherit (shell_work) aliases;
      shells = attrNames shell_work.initialization.body;
    };
    expectation = {
      aliases.kssh = "kitten ssh";
      shells = [ "zsh" ];
    };
  }
  {
    name =
      "kitty listens on a socket of the temporary directory "
      + "and starts the login shell by default";
    outcome = {
      inherit (filled_settings.remote_control) socket;
      inherit (filled_settings) shell;
    };
    expectation = {
      socket = "unix:/tmp/kitty";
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
    outcome = setting_value "listen_on" (machine "unix:/tmp/kitty" alice_socket);
    expectation = "unix:/tmp/alice";
  }
  {
    name = "kitty listens on the socket of its remote control";
    outcome = setting_value "listen_on" flavor_machine;
    expectation = "unix:/tmp/kitty";
  }
  {
    name = "kitty states no font and no color without an appearance";
    outcome = appearance_values (font_names ++ [ "background" ]) flavor_machine;
    expectation = [
      null
      null
      null
    ];
  }
  {
    name = "the monospace font of the appearance is the font of kitty with its size";
    outcome = appearance_values font_names (
      appearance_machine (font_appearance 12) "unix:/tmp/kitty" { }
    );
    expectation = [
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
    ] (appearance_machine theme_appearance "unix:/tmp/kitty" { });
    expectation = [
      "#cad3f5"
      "#24273a"
      "#ed8796"
      "#f4dbd6"
    ];
  }
  {
    name = "catppuccin macchiato colors kitty as its theme of catppuccin does";
    outcome = appearance_values (attrNames macchiato_colors) theme_machine;
    expectation = attrValues macchiato_colors;
  }
  {
    name = "kitty colors one mark of its own for every mark of the theme";
    outcome = appearance_values [
      "mark1_background"
      "mark2_background"
      "mark3_background"
      "mark4_background"
    ] theme_machine;
    expectation = [
      "#b7bdf8"
      "#c6a0f6"
      "#7dc4e4"
      null
    ];
  }
  {
    name = "the exception of the terminal of alice binds a color of its own";
    outcome = setting_value "color4" (
      appearance_machine theme_appearance "unix:/tmp/kitty" {
        alice.applications.terminal.appearance.theme.palette = {
          terminal.regular_colors.blue = "#0000ff";
        };
      }
    );
    expectation = "#0000ff";
  }
  {
    name = "the exception of the terminal of alice binds its monospace font";
    outcome = setting_value "font_size" (
      appearance_machine (font_appearance 12) "unix:/tmp/kitty" {
        alice.applications.terminal.appearance.fonts.monospace.size = 14;
      }
    );
    expectation = "14";
  }
  {
    name = "the exception of the terminal of alice binds a family of its own";
    outcome = setting_value "font_family" (
      appearance_machine (font_appearance 12) "unix:/tmp/kitty" {
        alice.applications.terminal.appearance.fonts.monospace.family =
          "Iosevka Nerd Font";
      }
    );
    expectation = "Iosevka Nerd Font";
  }
  {
    name = "the font the entry of alice states wins over that of the flavor";
    outcome = setting_value "font_size" (
      appearance_machine (font_appearance 12) "unix:/tmp/kitty" {
        alice.appearance.fonts.monospace.size = 14;
      }
    );
    expectation = "14";
  }
]

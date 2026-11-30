{ core, platform }:
let
  inherit (builtins)
    attrNames
    elemAt
    filter
    head
    match
    readFile
    ;
  inherit (core.module_system) contribution filling type;
  machine_assembly = import ../../../../../../application/machine_assembly {
    inherit core;
  };
  fixture = import ../../../../tests/fixture { inherit core platform; };
  kitty = platform.tree.nodes."flavors/applications/terminal".adapters.kitty;
  terminal_path = "preferences.alice.flavors.console.applications.terminal";
  appearance_machine =
    appearance: socket: preferences:
    machine_assembly {
      inherit (platform) tree;
      configuration = {
        system.users = {
          adapter = "account_database";
          accounts.alice = { };
        };
        flavors = {
          default_flavor = "console";
          console = {
            inherit appearance;
            applications.terminal = {
              adapter = "kitty";
              adapters.kitty.remote_control.socket = socket;
            };
          };
        };
        inherit preferences;
      };
    };
  machine = appearance_machine { };
  font_appearance = size: {
    fonts.monospace = {
      adapter = "iosevka_nerd_font";
      inherit size;
    };
  };
  theme_appearance.theme.adapter = "catppuccin";
  flavor_machine = machine "unix:/tmp/kitty" { };
  terminal_contributions =
    assembled_machine: assembled_machine.contributions.${terminal_path};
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
    let
      found = setting_line name assembled_machine;
    in
    if found == null then null else elemAt found 1;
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
    outcome = map core.error.description flavor_machine.errors;
    expectation = [ ];
  }
  {
    name = "kitty is the terminal of alice in her flavor";
    outcome = flavor_machine.interfaces.${terminal_path};
    expectation = {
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
      "#8aadf4"
    ];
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
    name = "the font the entry of alice states wins over that of the flavor";
    outcome = setting_value "font_size" (
      appearance_machine (font_appearance 12) "unix:/tmp/kitty" {
        alice.appearance.fonts.monospace.size = 14;
      }
    );
    expectation = "14";
  }
]

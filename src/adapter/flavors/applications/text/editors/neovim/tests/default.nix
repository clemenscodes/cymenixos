{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos)
    filling
    packages
    type
    ;
  inherit (builtins)
    attrNames
    head
    match
    readFile
    replaceStrings
    unsafeDiscardStringContext
    ;
  inherit (packages.lib) escapeRegex trim;
  inherit (fixture)
    instance
    shell_work
    program_names
    session_variables
    ;
  adapter =
    cymenixos.tree.nodes."flavors/applications/text/editors".adapters.neovim;
  editors = {
    adapter = [ "neovim" ];
    default_editor = "neovim";
  };
  applications.text = { inherit editors; };
  key = "text.editors.adapters.neovim";
  default_assembly = instance { inherit applications key; };
  inherit (default_assembly) interface;
  homes = default_assembly.realization.home;
  inherit (interface.comparison) difference merge;
  second_editors = {
    adapter = [
      "neovim"
      "zed"
    ];
    default_editor = "zed";
  };
  work_homes =
    (instance {
      applications.text.editors = second_editors;
      inherit key;
    }).realization.home;
  persistence = cymenixos.linux.field_values [
    "persistence"
    "directories"
  ] homes;
  shell_editors = editors // {
    adapters.neovim.shell = {
      aliases = [
        "nvim"
        "vim"
        "vi"
      ];
      bindings."^n" = "nvim .";
    };
  };
  shell_instance = instance {
    applications.text.editors = shell_editors;
    inherit key;
  };
  shell_realizations = shell_instance.realization.shell;
  shell_aliases = shell_instance.interface.aliases;
  plain_shell = shell_work default_assembly.realization.shell;
  program = "${filled_settings.package}/bin/nvim";
  argument_text = argument: argument.text;
  merge_layout = trim (readFile ../foreign_code/merge_layout.vim);
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
  configuration_preference.applications.text.editors = {
    adapters.neovim.configuration_directory = "/home/alice/nvim";
  };
  user_links =
    user:
    cymenixos.linux.field_values [ "links" ]
      (instance {
        inherit applications key user;
        alice = configuration_preference;
      }).realization.home;
  source_path = "/nix/store/0000000000000000000000000000000-source";
  source_preference.applications.text.editors = {
    adapters.neovim = {
      configuration_directory = "/home/alice/nvim";
      configuration_source = source_path;
    };
  };
  bare_source_preference.applications.text.editors = {
    adapters.neovim.configuration_source = source_path;
  };
  invocation_arguments = invocation: map argument_text invocation.arguments;
  user_invocations =
    user: alice:
    map invocation_arguments (
      cymenixos.linux.field_values
        [
          "activation"
        ]
        (instance {
          inherit
            applications
            key
            user
            alice
            ;
        }).realization.home
    );
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  theme_machine = fixture.machine {
    flavor.appearance.theme.adapter = "catppuccin";
  };
  theme_path = "preferences.alice.flavors.console.appearance.theme";
  machine_theme = theme_machine.outcome.interfaces.${theme_path};
  palette_template = readFile ../foreign_code/palette.lua;
  palette_text =
    background:
    replaceStrings [ "@mode@" ] [ background ] (
      cymenixos.appearance.palette_text machine_theme.palette palette_template
    );
  palette_directory =
    background:
    packages.linkFarm "neovim-palette" [
      {
        name = "colors/palette.lua";
        path = packages.writeText "palette.lua" (palette_text background);
      }
      {
        name = "plugin/palette.lua";
        path = ../foreign_code/activation.lua;
      }
    ];
  runtime_flag =
    background: "--cmd 'set runtimepath^=${palette_directory background}'";
  theme_outcome =
    node_value: theme:
    adapter.implementation {
      node = filling {
        type = adapter.port.settings;
        value = node_value;
      };
      settings = filling {
        type = adapter.settings;
        value = { };
      };
      entries.adapter = "neovim";
      dependencies = { inherit theme; };
    };
  outcome_program =
    outcome:
    (head (
      cymenixos.linux.field_values [ "programs" ] outcome.interface.realization.home
    ));
  runtime_pattern =
    background:
    unsafeDiscardStringContext ".*${escapeRegex (runtime_flag background)}.*";
  runtime_presence =
    background: outcome:
    let
      inherit (outcome_program outcome) buildCommand;
    in
    match (runtime_pattern background) (unsafeDiscardStringContext buildCommand)
    != null;
in
[
  {
    name = "a machine whose flavor names neovim assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "neovim installs its program for its user";
    outcome = program_names homes;
    expectation = [ "neovim" ];
  }
  {
    name = "the default editor neovim states nvim in EDITOR without associations";
    outcome = session_variables homes;
    expectation = [
      {
        name = "EDITOR";
        value = "nvim";
        separator = null;
      }
    ];
  }
  {
    name = "an editor the node does not name default states no EDITOR";
    outcome = session_variables work_homes;
    expectation = [ ];
  }
  {
    name = "the state, the data and the cache of neovim persist";
    outcome = persistence;
    expectation = [
      ".local/state/nvim"
      ".local/share/nvim"
      ".cache/nvim"
    ];
  }
  {
    name = "neovim gives the shell no alias and no key by default";
    outcome = {
      inherit (default_assembly.interface) aliases;
      initialization = plain_shell.initialization.body.z_shell or null;
    };
    expectation = {
      aliases = { };
      initialization = null;
    };
  }
  {
    name = "neovim gives the shell the aliases it declares, such as nvim, vim and vi";
    outcome = attrNames shell_aliases;
    expectation = [
      "nvim"
      "vi"
      "vim"
    ];
  }
  {
    name = "a declared binding of control and n opens the working directory in every zsh";
    outcome = (shell_work shell_realizations).initialization.body.z_shell;
    expectation = "bindkey -s '^n' 'nvim .\\n'\n";
  }
  {
    name = "every alias of neovim runs the nvim of its package";
    outcome = shell_aliases;
    expectation = {
      nvim = program;
      vim = program;
      vi = program;
    };
  }
  {
    name = "neovim names its command and its media types";
    outcome = interface.application;
    expectation = {
      command = "nvim";
      media_types = [
        "application/x-pie-executable"
        "application/octet-stream"
        "application/x-object"
      ];
    };
  }
  {
    name = "neovim offers Linux its desktop entry";
    outcome = default_assembly.realization.applications;
    expectation = [
      {
        command = "nvim";
        desktop_entry = "nvim.desktop";
        window_class = null;
      }
    ];
  }
  {
    name = "neovim shows a text inside a terminal";
    outcome = interface.surface;
    expectation = "terminal";
  }
  {
    name = "neovim compares two files read only, the revision beside the original";
    outcome = {
      inherit (difference) files;
      inherit (difference.invocation) program;
      arguments = map argument_text difference.invocation.arguments;
    };
    expectation = {
      inherit program;
      arguments = [
        "-R"
        "-f"
        "-d"
        "-c"
        "wincmd l"
      ];
      files = [
        "original"
        "revision"
      ];
    };
  }
  {
    name = "neovim merges in the layout of the former git, with the base second";
    outcome = {
      arguments = map argument_text merge.invocation.arguments;
      inherit (merge) files;
    };
    expectation = {
      arguments = [
        "-f"
        "-c"
        merge_layout
      ];
      files = [
        "current_version"
        "base"
        "incoming_version"
        "result"
      ];
    };
  }
  {
    name = "neovim has no directory of configuration by default";
    outcome = filled_settings.configuration_directory;
    expectation = null;
  }
  {
    name = "the directory of configuration alice prefers is linked in her home alone";
    outcome = {
      alice = user_links "alice";
      bob = user_links "bob";
    };
    expectation = {
      alice = [
        {
          path = ".config/nvim";
          target = "/home/alice/nvim";
        }
      ];
      bob = [ ];
    };
  }
  {
    name = "the package of neovim is a derivation, never a text";
    outcome = settings_errors { package = "neovim"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "neovim has no source of its configuration by default";
    outcome = filled_settings.configuration_source;
    expectation = null;
  }
  {
    name = "the directory and the source alice prefers copy the source there for her alone";
    outcome = {
      alice = user_invocations "alice" source_preference;
      bob = user_invocations "bob" source_preference;
    };
    expectation = {
      alice = [
        [
          "/home/alice/nvim"
          source_path
        ]
      ];
      bob = [ ];
    };
  }
  {
    name = "a directory without its source or a source without its directory copies nothing";
    outcome = {
      directory = user_invocations "alice" configuration_preference;
      source = user_invocations "alice" bare_source_preference;
    };
    expectation = {
      directory = [ ];
      source = [ ];
    };
  }
  {
    name = "the source of the configuration is a text, never a number";
    outcome = settings_errors { configuration_source = 7; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "neovim opens no position by default";
    outcome = interface.position;
    expectation = null;
  }
  {
    name = "neovim offers the position its setting states";
    outcome =
      let
        position_invocation = cymenixos.process.invocation "nvim" [
          "+@line@"
          "@file@"
        ];
        position_applications.text.editors = editors // {
          adapters.neovim.position = position_invocation;
        };
        position_assembly = instance {
          applications = position_applications;
          inherit key;
        };
      in
      map (
        argument: argument.text
      ) position_assembly.interface.position.invocation.arguments;
    expectation = [
      "+@line@"
      "@file@"
    ];
  }
  {
    name = "the palette of the theme of its user is the colorscheme neovim falls back to";
    outcome = runtime_presence "dark" (theme_outcome { } machine_theme);
    expectation = true;
  }
  {
    name = "the mode of the exception of the appearance sets the background of neovim";
    outcome = runtime_presence "light" (
      theme_outcome { appearance.theme.mode = "light_mode"; } machine_theme
    );
    expectation = true;
  }
  {
    name = "without a theme or with a declined one neovim runs its own package unchanged";
    outcome = map outcome_program [
      (theme_outcome { } null)
      (theme_outcome { appearance.theme = null; } machine_theme)
    ];
    expectation = [
      filled_settings.package
      filled_settings.package
    ];
  }
  {
    name = "the palette applies only where the configuration of the account names no colorscheme";
    outcome =
      match ".*if vim.g.colors_name == nil then.*" (
        readFile ../foreign_code/activation.lua
      ) != null;
    expectation = true;
  }
]

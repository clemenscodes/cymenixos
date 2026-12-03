{ cymenixos, platform }:
let
  inherit (cymenixos)
    contribution
    filling
    packages
    type
    ;
  inherit (builtins) attrNames readFile;
  inherit (packages.lib) trim;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    shell_work
    program_names
    session_variables
    ;
  adapter =
    cymenixos.tree.nodes."flavors/applications/text/editors".adapters.neovim;
  editors = {
    default_editor = "daily_editor";
    daily_editor.adapter = "neovim";
  };
  applications.text = { inherit editors; };
  key = "text.editors.daily_editor";
  default_assembly = instance { inherit applications key; };
  inherit (default_assembly) contributions interface;
  inherit (interface.comparison) difference merge;
  second_editors = editors // {
    work_editor.adapter = "neovim";
  };
  work_contributions =
    (instance {
      applications.text.editors = second_editors;
      key = "text.editors.work_editor";
    }).contributions;
  persistence = contribution.values [
    "persistence"
    "directories"
  ] contributions;
  shell_aliases = (shell_work contributions).aliases;
  program = "${filled_settings.package}/bin/nvim";
  argument_text = argument: argument.text;
  merge_layout = trim (readFile ../foreign_code/merge_layout.vim);
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
  configuration_preference.applications.text.editors.daily_editor = {
    adapters.neovim.configuration_directory = "/home/alice/nvim";
  };
  user_links =
    user:
    contribution.values [ "links" ]
      (instance {
        inherit applications key user;
        alice = configuration_preference;
      }).contributions;
  source_path = "/nix/store/0000000000000000000000000000000-source";
  source_preference.applications.text.editors.daily_editor = {
    adapters.neovim = {
      configuration_directory = "/home/alice/nvim";
      configuration_source = source_path;
    };
  };
  bare_source_preference.applications.text.editors.daily_editor = {
    adapters.neovim.configuration_source = source_path;
  };
  step_summary = step: {
    inherit (step) name predecessors;
    arguments = map argument_text step.invocation.arguments;
  };
  user_steps =
    user: alice:
    map step_summary (
      contribution.values
        [
          "activation"
          "steps"
        ]
        (instance {
          inherit
            applications
            key
            user
            alice
            ;
        }).contributions
    );
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a machine whose flavor names neovim assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "neovim installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "neovim" ];
  }
  {
    name = "the default editor neovim states nvim in EDITOR without associations";
    outcome = session_variables contributions;
    expectation = [
      {
        name = "EDITOR";
        value = "nvim";
        separator = null;
      }
    ];
  }
  {
    name = "an editor the collection does not name default states no EDITOR";
    outcome = session_variables work_contributions;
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
    name = "neovim gives the shell the aliases nvim, vim and vi";
    outcome = attrNames shell_aliases;
    expectation = [
      "nvim"
      "vi"
      "vim"
    ];
  }
  {
    name = "control and n open the working directory in neovim in every zsh";
    outcome = (shell_work contributions).initialization.body.zsh;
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
    name = "neovim names its command, its desktop entry and its media types";
    outcome = interface.application;
    expectation = {
      command = "nvim";
      desktop_entry = "nvim.desktop";
      media_types = [
        "application/x-pie-executable"
        "application/octet-stream"
        "application/x-object"
      ];
    };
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
      alice = user_steps "alice" source_preference;
      bob = user_steps "bob" source_preference;
    };
    expectation = {
      alice = [
        {
          name = "daily_editor_configuration_checkout";
          predecessors = [ ];
          arguments = [
            "/home/alice/nvim"
            source_path
          ];
        }
      ];
      bob = [ ];
    };
  }
  {
    name = "a directory without its source or a source without its directory copies nothing";
    outcome = {
      directory = user_steps "alice" configuration_preference;
      source = user_steps "alice" bare_source_preference;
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
]

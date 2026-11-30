{
  core,
  platform,
  packages,
}:
let
  inherit (builtins) attrNames readFile;
  inherit (packages.lib) trim;
  inherit (core.module_system) contribution filling type;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  inherit (fixture)
    instance
    shell_work
    program_names
    session_variables
    ;
  adapter =
    platform.tree.nodes."flavors/applications/text/editors".adapters.neovim;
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
    outcome = map core.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "neovim installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "neovim" ];
  }
  {
    name = "neovim leaves EDITOR to the associations of the person";
    outcome =
      session_variables contributions ++ session_variables work_contributions;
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
]

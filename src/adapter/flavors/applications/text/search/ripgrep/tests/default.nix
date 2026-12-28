{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling packages type;
  inherit (packages) lib writeText;
  inherit (lib) concatLines;
  inherit (fixture)
    instance
    program_names
    entry_paths
    file_source
    session_variables
    ;
  adapter =
    cymenixos.tree.nodes."flavors/applications/text/search".adapters.ripgrep;

  applications.text.search.adapter = [ "ripgrep" ];
  key = "text.search.adapters.ripgrep";
  default_assembly = instance { inherit applications key; };
  homes = default_assembly.realization.home;
  bob_instance = instance {
    inherit applications key;
    user = "bob";
  };
  configuration_path = ".config/ripgrep/ripgreprc";
  preference_source =
    user: alice:
    file_source configuration_path
      (instance {
        inherit
          applications
          key
          user
          alice
          ;
      }).realization.home;
  expected_source =
    arguments:
    let
      expected_file = writeText "ripgreprc" (concatLines arguments);
    in
    "${expected_file}";
  default_arguments = [
    "--max-columns=150"
    "--max-columns-preview"
    "--hidden"
    "--glob=!.git/*"
    "--smart-case"
    "--colors=line:style:bold"
  ];
  indifference.applications.text.search.case = "indifference";
  plain_numbers.applications.text.search.adapters.ripgrep.line_numbers.styles =
    [ ];
  unlimited_lines.applications.text.search.adapters.ripgrep.lines.width = null;
  narrow_lines.applications.text.search.lines = {
    width = 80;
    preview = false;
  };
  palette = {
    accent = "#89b4fa";
    subtext = "#a6adc8";
    highlight = "#f9e2af";
  };
  theme_outcome =
    {
      node_value ? { },
      theme ? null,
    }:
    adapter.implementation {
      node = filling {
        type = adapter.port.settings;
        value = node_value;
      };
      settings = filling {
        type = adapter.settings;
        value = { };
      };
      entries = {
        adapter = "ripgrep";
        user = "alice";
      };
      dependencies = { inherit theme; };
    };
  theme_source =
    arguments:
    file_source configuration_path (theme_outcome arguments)
    .interface.realization.home;
  theme_arguments = path_color: [
    "--max-columns=150"
    "--max-columns-preview"
    "--hidden"
    "--glob=!.git/*"
    "--smart-case"
    "--colors=path:fg:${path_color}"
    "--colors=line:fg:0xa6,0xad,0xc8"
    "--colors=match:fg:0xf9,0xe2,0xaf"
    "--colors=line:style:bold"
  ];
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
    name = "a machine whose flavor names ripgrep assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "ripgrep writes its file in the home";
    outcome = entry_paths "files" homes;
    expectation = [ configuration_path ];
  }
  {
    name = "ripgrep installs its program for its user";
    outcome = program_names homes;
    expectation = [ "ripgrep" ];
  }
  {
    name = "the session of every user names the file of ripgrep in its home";
    outcome = {
      alice = session_variables homes;
      bob = session_variables bob_instance.realization.home;
    };
    expectation = {
      alice = [
        {
          name = "RIPGREP_CONFIG_PATH";
          value = "/home/alice/.config/ripgrep/ripgreprc";
          separator = null;
        }
      ];
      bob = [
        {
          name = "RIPGREP_CONFIG_PATH";
          value = "/home/bob/.config/ripgrep/ripgreprc";
          separator = null;
        }
      ];
    };
  }
  {
    name = "the defaults write the arguments of the former ripgrep, one on every line";
    outcome = file_source configuration_path homes;
    expectation = expected_source default_arguments;
  }
  {
    name = "a search without regard to case ignores the case in ripgrep for alice alone";
    outcome = {
      alice = preference_source "alice" indifference;
      bob = preference_source "bob" indifference;
    };
    expectation = {
      alice = expected_source [
        "--max-columns=150"
        "--max-columns-preview"
        "--hidden"
        "--glob=!.git/*"
        "--ignore-case"
        "--colors=line:style:bold"
      ];
      bob = expected_source default_arguments;
    };
  }
  {
    name = "line numbers without a style give ripgrep no colors";
    outcome = preference_source "alice" plain_numbers;
    expectation = expected_source [
      "--max-columns=150"
      "--max-columns-preview"
      "--hidden"
      "--glob=!.git/*"
      "--smart-case"
    ];
  }
  {
    name = "the width and the preview of the node win over those of ripgrep";
    outcome = preference_source "alice" narrow_lines;
    expectation = expected_source [
      "--max-columns=80"
      "--hidden"
      "--glob=!.git/*"
      "--smart-case"
      "--colors=line:style:bold"
    ];
  }
  {
    name = "lines without a width cut nothing and preview nothing";
    outcome = preference_source "alice" unlimited_lines;
    expectation = expected_source [
      "--hidden"
      "--glob=!.git/*"
      "--smart-case"
      "--colors=line:style:bold"
    ];
  }
  {
    name = "the package of ripgrep is a derivation, never a text";
    outcome = settings_errors { package = "ripgrep"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a style of the line numbers is a noun of its three, never an adjective";
    outcome = settings_errors { line_numbers.styles = [ "bold" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the palette colours the paths, the line numbers and the matches of ripgrep";
    outcome = theme_source { theme = { inherit palette; }; };
    expectation = expected_source (theme_arguments "0x89,0xb4,0xfa");
  }
  {
    name = "an exception of the accent colours the paths of ripgrep alone";
    outcome = theme_source {
      theme = { inherit palette; };
      node_value.appearance.theme.palette.accent = "#ff0000";
    };
    expectation = expected_source (theme_arguments "0xff,0x00,0x00");
  }
  {
    name = "ripgrep retains its own colours where the node declines the theme";
    outcome = theme_source {
      theme = { inherit palette; };
      node_value.appearance.theme = null;
    };
    expectation = expected_source default_arguments;
  }
  {
    name = "ripgrep offers rg of its package as its program";
    outcome = default_assembly.interface.program;
    expectation = "${cymenixos.packages.ripgrep}/bin/rg";
  }
  {
    name = "ripgrep offers rg-lines as the program that lists every line below a directory";
    outcome = baseNameOf default_assembly.interface.line_listing;
    expectation = "rg-lines";
  }
  {
    name = "the interface of ripgrep conforms to the port of the search";
    outcome = type.errors {
      type = adapter.port.interface;
      value = default_assembly.interface;
    };
    expectation = [ ];
  }
  {
    name = "ripgrep retains its own colours without a theme";
    outcome = theme_source { };
    expectation = expected_source default_arguments;
  }
]

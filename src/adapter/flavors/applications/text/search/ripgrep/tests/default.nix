{ cymenixos, platform }:
let
  inherit (cymenixos) packages type;
  inherit (packages) lib writeText;
  inherit (lib) concatLines;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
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
  inherit (default_assembly) contributions;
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
      }).contributions;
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
  unlimited_lines.applications.text.search.lines.width = null;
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
    name = "ripgrep places its file in the home";
    outcome = entry_paths "files" contributions;
    expectation = [ configuration_path ];
  }
  {
    name = "ripgrep installs its program for its user";
    outcome = program_names contributions;
    expectation = [ "ripgrep" ];
  }
  {
    name = "the session of every user names the file of ripgrep in its home";
    outcome = {
      alice = session_variables contributions;
      bob = session_variables bob_instance.contributions;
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
    outcome = file_source configuration_path contributions;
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
]

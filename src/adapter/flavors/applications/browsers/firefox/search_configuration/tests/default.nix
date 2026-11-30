_:
let
  inherit (builtins) functionArgs match;
  search_configuration = import ../.;
  command_pattern = ".*mozlz4a \"[$]configurationPath\" \"[$]out\".*";
  recorded_derivation = search_configuration {
    mozlz4a = "mozlz4a";
    stdenvNoCC.mkDerivation = attributes: attributes;
    configuration = "{}";
  };
in
[
  {
    name = "the search configuration names the file it compresses";
    outcome = recorded_derivation.name;
    expectation = "search.json.mozlz4";
  }
  {
    name = "the search configuration reads its configuration from a file";
    outcome = recorded_derivation.passAsFile;
    expectation = [ "configuration" ];
  }
  {
    name = "the search configuration compresses with mozlz4a";
    outcome = recorded_derivation.nativeBuildInputs;
    expectation = [ "mozlz4a" ];
  }
  {
    name = "the search configuration passes its configuration through";
    outcome = recorded_derivation.configuration;
    expectation = "{}";
  }
  {
    name = "the search configuration compresses the file into the output";
    outcome = match command_pattern recorded_derivation.buildCommand;
    expectation = [ ];
  }
  {
    name = "the search configuration requires its three arguments";
    outcome = functionArgs search_configuration;
    expectation = {
      mozlz4a = false;
      stdenvNoCC = false;
      configuration = false;
    };
  }
]

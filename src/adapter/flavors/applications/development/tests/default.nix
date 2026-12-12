{ cymenixos }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos.tree.ports.flavors.applications) development;
  inherit (development) assistants version_control;
  inherit (version_control) clients forges;
  presence_name = port: port.presence.name;
  cardinality_name = port: port.adapters.name;
  dependency_names = port: attrNames port.dependencies;
in
[
  {
    name = "every port of development is an option of the flavor";
    outcome = map presence_name [
      version_control
      clients
      forges
      assistants
    ];
    expectation = [
      "option"
      "option"
      "option"
      "option"
    ];
  }
  {
    name = "a person selects the clients, the forges and the assistants as lists";
    outcome = map cardinality_name [
      clients
      forges
      assistants
    ];
    expectation = [
      "list"
      "list"
      "list"
    ];
  }
  {
    name = "the clients depend on the version control, the fonts, the region and the theme";
    outcome = {
      clients = dependency_names clients;
      version_control = dependency_names version_control;
      forges = dependency_names forges;
    };
    expectation = {
      clients = [
        "fonts"
        "region"
        "theme"
        "version_control"
      ];
      version_control = [ "forges" ];
      forges = [ "theme" ];
    };
  }
]

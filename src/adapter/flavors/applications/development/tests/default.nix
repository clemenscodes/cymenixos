{ core, platform }:
let
  inherit (builtins) attrNames;
  inherit (platform.tree.ports.flavors.applications) development;
  inherit (development) assistants version_control;
  inherit (version_control) clients forges;
  presence_name = port: port.presence.name;
  entry_name = port: port.entry;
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
    name = "a person names every client, forge and assistant as an entry";
    outcome = map entry_name [
      clients
      forges
      assistants
    ];
    expectation = [
      "client"
      "forge"
      "assistant"
    ];
  }
  {
    name = "the clients depend on the version control and the theme, and it on the forges";
    outcome = {
      clients = dependency_names clients;
      version_control = dependency_names version_control;
      forges = dependency_names forges;
    };
    expectation = {
      clients = [
        "theme"
        "version_control"
      ];
      version_control = [ "forges" ];
      forges = [ "theme" ];
    };
  }
]

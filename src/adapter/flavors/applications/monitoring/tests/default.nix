{ cymenixos }:
let
  inherit (cymenixos.tree.ports.flavors.applications.monitoring) resources;
in
[
  {
    name = "the monitor of the resources is an option of the flavor";
    outcome = resources.presence.name;
    expectation = "option";
  }
  {
    name = "the monitor of the resources depends on the keyboard and the theme alone";
    outcome = builtins.attrNames resources.dependencies;
    expectation = [
      "keyboard"
      "theme"
    ];
  }
]

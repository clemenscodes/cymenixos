{ platform }:
let
  inherit (platform.tree.ports.flavors.applications.monitoring) resources;
in
[
  {
    name = "the monitor of the resources is an option of the flavor";
    outcome = resources.presence.name;
    expectation = "option";
  }
  {
    name = "the monitor of the resources depends on no other port";
    outcome = resources.dependencies;
    expectation = { };
  }
]

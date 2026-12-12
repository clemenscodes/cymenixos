{ cymenixos, ... }:
let
  inherit (cymenixos.tree.ports.flavors.appearance) toolkits;
  marker_name = marker: marker.name;
in
[
  {
    name = "the toolkits of a flavor are an option";
    outcome = toolkits.presence.name;
    expectation = "option";
  }
  {
    name = "replacing the adapter of a toolkit costs an activation";
    outcome = toolkits.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the toolkits are a role of a user";
    outcome = map marker_name toolkits.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an entry of the toolkits is a toolkit";
    outcome = toolkits.entry;
    expectation = "toolkit";
  }
  {
    name = "a toolkit reads the font of text and the monospaced font";
    outcome = builtins.attrNames toolkits.dependencies.fonts;
    expectation = [
      "monospace"
      "text"
    ];
  }
]

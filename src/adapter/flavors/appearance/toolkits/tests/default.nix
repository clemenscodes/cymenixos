{ cymenixos, ... }:
let
  inherit (cymenixos.tree.ports.flavors.appearance) toolkits;
  inherit (cymenixos.tree.nodes."flavors/appearance/toolkits".adapters) gtk;
  marker_name = marker: marker.name;
in
[
  {
    name = "the toolkits of a flavor are an option";
    outcome = toolkits.adapters.name;
    expectation = "multiple";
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
  {
    name = "gtk reads the cursor, which the port of the toolkits leaves out";
    outcome = {
      port = toolkits.dependencies ? cursor;
      gtk = gtk.dependencies.cursor.element.port.key;
    };
    expectation = {
      port = false;
      gtk = "flavors.(flavor).appearance.cursor";
    };
  }
]

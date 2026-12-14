{ cymenixos, ... }:
let
  inherit (cymenixos.tree) nodes;
  input = nodes."flavors/input";
  cardinality_name = name: nodes."flavors/input/${name}".port.adapters.name;
in
[
  {
    name = "the input is a scope without a port of its own";
    outcome = input.variant;
    expectation = "scope";
  }
  {
    name = "the input contains the keyboard and the pointer";
    outcome = input.children;
    expectation = [
      "keyboard"
      "pointer"
    ];
  }
  {
    name = "the keyboard and the pointer are options";
    outcome = map cardinality_name input.children;
    expectation = [
      "optional"
      "optional"
    ];
  }
]

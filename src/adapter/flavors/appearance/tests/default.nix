{ cymenixos, ... }:
let
  inherit (cymenixos.tree) nodes;
  appearance = nodes."flavors/appearance";
  fonts = nodes."flavors/appearance/fonts";
  cardinality_name = identifier: nodes.${identifier}.port.adapters.name;
  port_identifiers = [
    "flavors/appearance/theme"
    "flavors/appearance/cursor"
    "flavors/appearance/icons"
    "flavors/appearance/fonts"
    "flavors/appearance/fonts/text"
    "flavors/appearance/fonts/monospace"
    "flavors/appearance/fonts/symbols"
    "flavors/appearance/toolkits"
  ];
in
[
  {
    name = "the appearance is a scope without a port of its own";
    outcome = appearance.variant;
    expectation = "scope";
  }
  {
    name = "the appearance contains its theme, cursor, icons, fonts and toolkits";
    outcome = appearance.children;
    expectation = [
      "cursor"
      "fonts"
      "icons"
      "theme"
      "toolkits"
    ];
  }
  {
    name = "the fonts contain a port for every use and no map of fonts";
    outcome = fonts.children;
    expectation = [
      "monospace"
      "serif"
      "symbols"
      "text"
    ];
  }
  {
    name = "every port of the appearance may be left out, the toolkits as entries";
    outcome = map cardinality_name port_identifiers;
    expectation = [
      "optional"
      "optional"
      "optional"
      "optional"
      "optional"
      "optional"
      "optional"
      "multiple"
    ];
  }
]

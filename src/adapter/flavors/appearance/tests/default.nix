{ cymenixos, ... }:
let
  inherit (cymenixos.tree) nodes;
  appearance = nodes."flavors/appearance";
  fonts = nodes."flavors/appearance/fonts";
  presence_name = identifier: nodes.${identifier}.port.presence.name;
  option_name = _: "option";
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
    name = "every port of the appearance is an option";
    outcome = map presence_name port_identifiers;
    expectation = map option_name port_identifiers;
  }
]

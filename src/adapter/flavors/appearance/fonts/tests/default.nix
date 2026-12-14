{ cymenixos, ... }:
let
  inherit (builtins) attrNames mapAttrs;
  inherit (cymenixos.tree.ports.flavors.appearance) fonts;
  marker_name = marker: marker.name;
  dependency_summary = _: dependency: {
    inherit (dependency) variant;
    port = dependency.element.port.key;
  };
in
[
  {
    name = "the fonts of a flavor are an option";
    outcome = fonts.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the adapter of the fonts costs an activation";
    outcome = fonts.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "the fonts are a role of a user";
    outcome = map marker_name fonts.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "the fonts depend on the font of every use";
    outcome = attrNames fonts.dependencies.fonts;
    expectation = [
      "monospace"
      "serif"
      "symbols"
      "text"
    ];
  }
  {
    name = "every use of a font is an option of the fonts";
    outcome = mapAttrs dependency_summary fonts.dependencies.fonts;
    expectation = {
      monospace = {
        variant = "option";
        port = "flavors.(flavor).appearance.fonts.monospace";
      };
      serif = {
        variant = "option";
        port = "flavors.(flavor).appearance.fonts.serif";
      };
      symbols = {
        variant = "option";
        port = "flavors.(flavor).appearance.fonts.symbols";
      };
      text = {
        variant = "option";
        port = "flavors.(flavor).appearance.fonts.text";
      };
    };
  }
]

{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    adapter
    contribution
    ports
    ;
  inherit (ports) preferences;
  variable = name: value: { inherit name value; };
in
adapter {
  port = ports.flavors.input.keyboard;
  name = "xkb";
  receivers = [ preferences ];
  implementation =
    { node, ... }:
    let
      inherit (node)
        layout
        variant
        options
        repetition
        ;
      variant_text = if variant == null then "" else variant;
      variables = [
        (variable "XKB_DEFAULT_LAYOUT" layout)
        (variable "XKB_DEFAULT_VARIANT" variant_text)
        (variable "XKB_DEFAULT_OPTIONS" (concatStringsSep "," options))
      ];
    in
    {
      interface = {
        inherit
          layout
          variant
          options
          repetition
          ;
      };
      contributions = [
        (contribution preferences {
          session = { inherit variables; };
        })
      ];
    };
}

{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (packages.lib) optional;
  variable = name: value: { inherit name value; };
in
adapter {
  port = ports.flavors.input.keyboard;
  name = "xkb";
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  settings = structure "xkb" {
    package = structure.field type.derivation {
      default = packages.xkeyboard_config;
    };
  };
  implementation =
    { node, settings, ... }:
    let
      inherit (node)
        model
        layout
        variant
        options
        repetition
        bindings
        ;
      variant_text = if variant == null then "" else variant;
      model_variables = optional (model != null) (variable "XKB_DEFAULT_MODEL" model);
      variables = model_variables ++ [
        (variable "XKB_DEFAULT_LAYOUT" layout)
        (variable "XKB_DEFAULT_VARIANT" variant_text)
        (variable "XKB_DEFAULT_OPTIONS" (concatStringsSep "," options))
      ];
    in
    {
      interface = {
        inherit
          model
          layout
          variant
          options
          repetition
          bindings
          ;
        session_variables = [
          {
            name = "XKB_CONFIG_ROOT";
            value = "${settings.package}/share/X11/xkb";
            separator = null;
          }
        ];
        realization.home = [ { session = { inherit variables; }; } ];
      };
    };
}

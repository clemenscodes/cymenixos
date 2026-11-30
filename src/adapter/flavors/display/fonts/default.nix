{ core, ... }:
let
  inherit (core.module_system)
    cost
    port
    presence
    structure
    type
    ;
  inherit (structure) field list_field;
  families = structure "font families" {
    monospace = field type.text { };
    sans_serif = field type.text { };
    serif = field type.text { };
    emoji = field type.text { default = "Noto Color Emoji"; };
  };
  replacement = structure "font replacement" {
    family = field type.text { };
    families = list_field type.text;
  };
in
port {
  adapter_cost = cost.activation;
  presence = presence.option;
  markers = [ core.authority.machine_marker ];
  settings = structure "fonts" {
    families = field families { };
    replacement = field replacement { };
  };
}

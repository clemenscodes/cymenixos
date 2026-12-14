{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field;
  application = structure "linux application" {
    command = field type.text { };
    desktop_entry = field (type.option type.text) { default = null; };
    window_class = field (type.option type.text) { default = null; };
  };
in
{
  inherit application;
}

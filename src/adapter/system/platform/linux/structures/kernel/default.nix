{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field list_field;
  modules = structure "kernel modules" {
    start = list_field type.text;
    configuration = field type.text { default = ""; };
    refusals = field (type.list type.text) { default = [ "snd_pcsp" ]; };
  };
in
{
  inherit modules;
}

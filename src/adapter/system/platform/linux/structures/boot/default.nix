{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field;
  files = structure "boot files" {
    directory = field type.text { default = "/boot/cymenixos"; };
    mount_point = field type.text { default = "/"; };
  };
in
{
  inherit files;
}

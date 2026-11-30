{ module_system }:
let
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  application = structure "application" {
    command = field type.text { };
    media_types = list_field type.text;
  };
in
{
  structures = { inherit application; };
}

{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field;
in
{
  offer = structure "secret offer" (
    core.secrets.structures.offer.fields
    // {
      mode = field type.text { default = "0400"; };
    }
  );
}

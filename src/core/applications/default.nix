{ module_system }:
let
  inherit (module_system) dependency structure type;
  inherit (structure) field list_field;
  application = structure "application" {
    command = field type.text { };
    media_types = list_field type.text;
  };
  role = place: { inherit (place) name path; };
  roles = dependencies: map role (dependency.places dependencies);
in
{
  structures = { inherit application; };
  inherit roles;
}

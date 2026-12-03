{ module_system }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    filter
    genList
    length
    ;
  inherit (module_system) dependency structure type;
  inherit (structure) field list_field;
  application = structure "application" {
    command = field type.text { };
    media_types = list_field type.text;
  };
  entries_presence = place: place.type.variant == "map";
  collection_presence =
    place: (place.type.element.variant or null) == "collection";
  role_presence = place: !(collection_presence place);
  role =
    place:
    let
      inherit (place) path;
      level_path = genList (elemAt path) (length path - 1);
    in
    if entries_presence place then
      {
        name = concatStringsSep "." level_path;
        path = level_path;
        placeholder = place.type.element.port.entry;
      }
    else
      {
        inherit (place) name path;
        placeholder = null;
      };
  roles =
    dependencies: map role (filter role_presence (dependency.places dependencies));
in
{
  structures = { inherit application; };
  inherit roles;
}

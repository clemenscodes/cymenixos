{ core }:
let
  inherit (builtins) elem foldl';
  inherit (core) error;
  inherit (core.module_system) structure type;
  inherit (structure) field option_field specification;
  concepts = core.security.structures.authentication;
  extension =
    name: concept: fields:
    let
      plain = structure name (concept.fields // fields);
    in
    foldl' specification plain concept.specifications;
  factor = extension "authentication factor" concepts.factor {
    module = field type.text { };
  };
  module_kinds = [
    "keyring"
    "runtime_directory"
    "session_registration"
  ];
  module_errors =
    { value, path, ... }:
    let
      inherit (value) kind;
      module = value.module or null;
      field_arguments = {
        path = path ++ [ "module" ];
        structure_name = "authentication participant";
        variant_name = kind;
      };
      requirement = elem kind module_kinds;
      presence = module != null;
    in
    if requirement && !presence then
      [ (error.absence.variant_field field_arguments) ]
    else if !requirement && presence then
      [ (error.excess.variant_field field_arguments) ]
    else
      [ ];
  plain_participant =
    extension "authentication participant" concepts.participant
      {
        module = option_field type.text;
      };
  participant = specification plain_participant { errors = module_errors; };
  work = structure "authentication work" (
    concepts.work.fields
    // {
      factors = structure.list_field factor;
      participants = structure.list_field participant;
    }
  );
in
{
  authentication = {
    inherit factor participant work;
  };
}

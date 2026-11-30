{ core, services }:
let
  inherit (core) error;
  inherit (core.module_system) structure type;
  inherit (structure) field list_field;
  inherit (services) message;
  concepts = core.permission.structures;
  realization_names = [
    "group"
    "messages"
  ];
  realization_errors =
    { value, path, ... }:
    let
      group = value.group or null;
      messages = value.messages or [ ];
      group_presence = group != null;
      message_presence = messages != [ ];
      alternative_arguments = {
        inherit path;
        structure_name = "realization";
        field_names = realization_names;
      };
      absence_error = error.absence.alternative alternative_arguments;
      excess_error = error.excess.alternative alternative_arguments;
    in
    if group_presence && message_presence then
      [ excess_error ]
    else if group_presence || message_presence then
      [ ]
    else
      [ absence_error ];
  plain_realization = structure "realization" (
    concepts.realization.fields
    // {
      group = field (type.option type.text) { default = null; };
      messages = list_field message;
    }
  );
  realization = structure.specification plain_realization {
    errors = realization_errors;
  };
  work = structure "authorization work" (
    concepts.work.fields
    // {
      realizations = list_field realization;
    }
  );
in
{
  inherit realization work;
}

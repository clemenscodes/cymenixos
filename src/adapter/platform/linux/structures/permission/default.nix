{ core, services }:
let
  inherit (builtins) filter length;
  inherit (core) error;
  inherit (core.module_system) structure type;
  inherit (structure) field list_field;
  inherit (services) message;
  concepts = core.permission.structures;
  realization_names = [
    "group"
    "messages"
    "elevation"
    "action_identities"
  ];
  realization_errors =
    { value, path, ... }:
    let
      group = value.group or null;
      messages = value.messages or [ ];
      elevation = value.elevation or null;
      action_identities = value.action_identities or [ ];
      presences = [
        (group != null)
        (messages != [ ])
        (elevation != null)
        (action_identities != [ ])
      ];
      presence_count = length (filter (presence: presence) presences);
      alternative_arguments = {
        inherit path;
        structure_name = "realization";
        field_names = realization_names;
      };
      absence_error = error.absence.alternative alternative_arguments;
      excess_error = error.excess.alternative alternative_arguments;
    in
    if presence_count > 1 then
      [ excess_error ]
    else if presence_count == 1 then
      [ ]
    else
      [ absence_error ];
  elevation_groups = structure "elevation groups" {
    passage = field type.text { };
    confirmation = field type.text { };
    conjunction = field type.text { };
  };
  elevation = structure "elevation" {
    mechanism = field concepts.mechanism { };
    groups = field elevation_groups { };
  };
  plain_realization = structure "realization" (
    concepts.realization.fields
    // {
      group = field (type.option type.text) { default = null; };
      messages = list_field message;
      elevation = field (type.option elevation) { default = null; };
      action_identities = list_field type.text;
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

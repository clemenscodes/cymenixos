{ core }:
records:
let
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    filter
    groupBy
    head
    length
    mapAttrs
    replaceStrings
    unsafeDiscardStringContext
    ;
  inherit (core) error;
  inherit (core.module_system.table) identity;
  record_variables =
    record:
    let
      variable_record = variable: {
        inherit (record) path;
        inherit variable;
      };
    in
    map variable_record record.variables;
  variable_records = concatMap record_variables records;
  record_name = variable_record: variable_record.variable.name;
  named_records = groupBy record_name variable_records;
  record_value = variable_record: variable_record.variable.value;
  record_separator = variable_record: variable_record.variable.separator or null;
  separator_presence = variable_record: record_separator variable_record != null;
  record_path = variable_record: variable_record.path;
  joined_value =
    name_records:
    let
      separated_records = filter separator_presence name_records;
      separator = record_separator (head separated_records);
      values = map record_value name_records;
    in
    if separated_records == [ ] then
      head values
    else
      concatStringsSep separator values;
  collision_presence =
    name:
    let
      name_records = named_records.${name};
      values = map record_value name_records;
      separated_records = filter separator_presence name_records;
      value_texts = map unsafeDiscardStringContext values;
      distinct_values = attrNames (groupBy identity value_texts);
    in
    separated_records == [ ] && length distinct_values > 1;
  collision_error =
    name:
    error.collision.contribution {
      path = [
        "session_variables"
        name
      ];
      contributors = map record_path named_records.${name};
    };
  collision_names = filter collision_presence (attrNames named_records);
  escaped_value = replaceStrings [ "\\" "\"" "`" ] [ "\\\\" "\\\"" "\\`" ];
in
{
  variables = mapAttrs (_: joined_value) named_records;
  errors = map collision_error collision_names;
  inherit escaped_value;
}

{
  lib,
  command_assembly,
  field_values,
}:
let
  inherit (builtins) listToAttrs;
  inherit (lib) unique;
  command_variable = variable: {
    inherit (variable) name value;
  };
  command_values = root_values: {
    programs = unique (field_values [ "command" "programs" ] root_values);
    variables = listToAttrs (
      map command_variable (
        unique (field_values [ "command" "variables" ] root_values)
      )
    );
  };
  command = root_values: command_assembly (command_values root_values);
in
{
  inherit command_values command;
}

{ packages }:
{
  placeholder,
  variable_name,
  collection,
  entries,
  command,
}:
let
  inherit (packages.lib) optional;
  default_entry = collection."default_${placeholder}";
  default_presence = default_entry == entries.${placeholder};
  variable = {
    name = variable_name;
    value = command;
  };
in
optional default_presence variable

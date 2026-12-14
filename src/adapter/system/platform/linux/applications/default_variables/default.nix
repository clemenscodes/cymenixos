{ packages }:
{
  variable_name,
  default,
  command,
}:
let
  inherit (packages.lib) optional;
  variable = {
    name = variable_name;
    value = command;
  };
in
optional default variable

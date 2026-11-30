{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field;
  login = structure "login" (
    core.login.structures.login.fields
    // {
      password_file = field (type.option type.text) { default = null; };
    }
  );
in
{
  inherit login;
}

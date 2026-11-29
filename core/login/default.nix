{module_system}: let
  inherit (module_system) structure type;
  login = structure.closed "login" {
    password_file = structure.field (type.option type.text) {default = null;};
  };
in {
  structures = {inherit login;};
  extension.fields.login = structure.field (type.option login) {default = null;};
}

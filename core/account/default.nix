{module_system}: environment: let
  inherit (module_system) structure type;
in
  structure.closed "account" {
    environment = structure.field (type.option environment) {default = null;};
  }

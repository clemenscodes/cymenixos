{ module_system }:
let
  inherit (module_system) structure type;
  inherit (structure) field;
  login = structure "login" {
    shell = field (type.option type.derivation) { default = null; };
  };
in
{
  structures = { inherit login; };
}

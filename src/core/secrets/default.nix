{ module_system }:
let
  inherit (module_system) structure type;
  inherit (structure) field;
  secret = structure "secret" {
    name = field type.text { };
    owner = field (type.option type.text) { default = null; };
  };
  identities = structure "identities" {
    decryption = field type.text { };
  };
in
{
  structures = { inherit secret identities; };
}

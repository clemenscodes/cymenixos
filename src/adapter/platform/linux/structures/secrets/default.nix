{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field;
  concepts = core.secrets.structures;
  secret = structure "secret" (
    concepts.secret.fields
    // {
      mode = field type.text { default = "0400"; };
    }
  );
  identities = structure "identities" (
    concepts.identities.fields
    // {
      remote_shell = field (type.option type.text) { default = null; };
    }
  );
in
{
  inherit secret identities;
}

{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field;
  application = structure "application" (
    core.applications.structures.application.fields
    // {
      desktop_entry = field (type.option type.text) { default = null; };
    }
  );
  interface = structure "application interface" {
    application = field application { };
  };
in
{
  inherit application interface;
}

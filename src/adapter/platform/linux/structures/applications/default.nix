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
  tool_interface = structure "tool interface" (
    interface.fields
    // {
      default = field type.boolean { default = false; };
    }
  );
in
{
  inherit application interface tool_interface;
}

{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field list_field;
  application = structure "application" (
    core.applications.structures.application.fields
    // {
      desktop_entry = field (type.option type.text) { default = null; };
      window_class = field (type.option type.text) { default = null; };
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
  sockets = structure "application sockets" {
    local = field type.text { };
    forwarding_directory = field type.text { };
  };
  forwardings = structure "application forwardings" {
    origins = list_field type.text;
  };
in
{
  inherit
    application
    interface
    tool_interface
    sockets
    forwardings
    ;
}

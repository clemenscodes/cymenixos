{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field list_field;
  concepts = core.services.structures;
  device_access = structure "device access" (
    concepts.device_access.fields
    // {
      session_marker = field (type.option type.text) { default = null; };
    }
  );
  device_work = structure "device work" {
    rules = field concepts.device_rules { default = { }; };
    access = list_field device_access;
  };
  message = structure "bus message" {
    destination = field type.text { };
    interface = field (type.option type.text) { default = null; };
    member = field (type.option type.text) { default = null; };
  };
  bus_access = structure "bus access" {
    accounts = list_field type.text;
    messages = list_field message;
  };
  bus_work = structure "bus work" {
    providers = list_field type.derivation;
    access = list_field bus_access;
  };
in
{
  inherit
    device_access
    device_work
    message
    bus_access
    bus_work
    ;
}

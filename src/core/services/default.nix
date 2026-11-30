{
  module_system,
  process,
}:
let
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  inherit (process.structures) invocation step;
  service_log = structure "service log" {
    name = field type.text { };
  };
  service = structure "service" {
    name = field type.text { };
    invocation = field invocation { };
    log = field (type.option service_log) { default = null; };
  };
  system_work = structure "system work" {
    services = list_field service;
    start_steps = list_field step;
  };
  account_services = structure "account services" {
    login = list_field service;
    graphical_session = list_field service;
  };
  account_work = structure "account work" {
    services = field account_services { default = { }; };
  };
  device_rules = structure "device rules" {
    files = list_field type.text;
    derivations = list_field type.derivation;
  };
  device_access = structure "device access" {
    kind_name = field type.text { };
    accounts = list_field type.text;
  };
  device_work = structure "device work" {
    rules = field device_rules { default = { }; };
    access = list_field device_access;
  };
in
{
  service = name: program: {
    inherit name;
    invocation = process.invocation program [ ];
  };
  structures = {
    inherit service device_rules device_access;
    work = {
      system = system_work;
      account = account_work;
      device = device_work;
    };
  };
}

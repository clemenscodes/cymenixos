{
  module_system,
  process,
  error,
}:
let
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  inherit (process.structures) invocation step;
  service_log = structure "service log" {
    name = field type.text { };
  };
  readiness_variants = type.enumeration [
    "execution"
    "notification"
    "probe"
  ];
  readiness_errors =
    { value, path, ... }:
    let
      variant = value.variant or "execution";
      probe = value.probe or null;
      field_arguments = {
        path = path ++ [ "probe" ];
        structure_name = "service readiness";
        variant_name = variant;
      };
      probe_absence = error.absence.variant_field field_arguments;
      probe_excess = error.excess.variant_field field_arguments;
    in
    if variant == "probe" && probe == null then
      [ probe_absence ]
    else if variant != "probe" && probe != null then
      [ probe_excess ]
    else
      [ ];
  plain_readiness = structure "service readiness" {
    variant = field readiness_variants { default = "execution"; };
    probe = field (type.option invocation) { default = null; };
  };
  service_readiness = structure.specification plain_readiness {
    errors = readiness_errors;
  };
  service = structure "service" {
    name = field type.text { };
    invocation = field invocation { };
    log = field (type.option service_log) { default = null; };
    dependencies = list_field type.port;
    readiness = field service_readiness { default = { }; };
  };
  system_work = structure "system work" {
    services = list_field service;
    start_steps = list_field step;
    shutdown_steps = list_field step;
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
    inherit
      service
      service_readiness
      device_rules
      device_access
      ;
    work = {
      system = system_work;
      account = account_work;
      device = device_work;
    };
  };
}

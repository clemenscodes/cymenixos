{
  module_system,
  process,
  error,
}:
let
  inherit (builtins) concatMap;
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  inherit (process.structures) duration invocation;
  service_log = structure "service log" {
    name = field type.text { };
  };
  readiness_variants = type.enumeration [
    "execution"
    "notification"
    "probe"
    "bus_name"
  ];
  variant_fields = [
    "probe"
    "bus_name"
  ];
  readiness_errors =
    { value, path, ... }:
    let
      variant = value.variant or "execution";
      field_errors =
        field_name:
        let
          field_value = value.${field_name} or null;
          field_arguments = {
            path = path ++ [ field_name ];
            structure_name = "service readiness";
            variant_name = variant;
          };
          field_absence = error.absence.variant_field field_arguments;
          field_excess = error.excess.variant_field field_arguments;
        in
        if variant == field_name && field_value == null then
          [ field_absence ]
        else if variant != field_name && field_value != null then
          [ field_excess ]
        else
          [ ];
    in
    concatMap field_errors variant_fields;
  plain_readiness = structure "service readiness" {
    variant = field readiness_variants { default = "execution"; };
    probe = field (type.option invocation) { default = null; };
    bus_name = field (type.option type.text) { default = null; };
  };
  service_readiness = structure.specification plain_readiness {
    errors = readiness_errors;
  };
  service = structure "service" {
    name = field type.text { };
    invocation = field invocation { };
    paths = list_field type.text;
    log = field (type.option service_log) { default = null; };
    dependencies = list_field type.port;
    awaited_ports = list_field type.port;
    readiness = field service_readiness { default = { }; };
  };
  system_probes = structure "system probes" {
    bus_name = field (type.option invocation) { default = null; };
  };
  system_phases = structure "system phases" {
    start = list_field invocation;
    shutdown = list_field invocation;
  };
  system_work = structure "system work" {
    services = list_field service;
    probes = field system_probes { default = { }; };
    phases = field system_phases { default = { }; };
  };
  account_services = structure "account services" {
    login = list_field service;
    graphical_session = list_field service;
  };
  account_work = structure "account work" {
    services = field account_services { default = { }; };
  };
  task_time = structure "task time" {
    hour = field (type.option type.integer) { default = null; };
    minute = field type.integer { default = 0; };
    delay_bound = field duration { default.milliseconds = 0; };
  };
  task = structure "task" {
    name = field type.text { };
    invocation = field invocation { };
    paths = list_field type.text;
    time = field task_time { default = { }; };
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
      task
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

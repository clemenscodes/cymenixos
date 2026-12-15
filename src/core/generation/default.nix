{
  module_system,
  process,
}:
let
  inherit (module_system) structure type;
  inherit (module_system.tree) key_text;
  inherit (structure) field list_field;
  inherit (process.structures) invocation;
  configuration_file = structure "configuration file" {
    path = field type.text { };
    source = field type.text { };
  };
  managed_link = structure "managed link" {
    path = field type.text { };
    target = field type.text { };
  };
  account_record = structure "account record" {
    name = field type.text { };
  };
  service_account = structure "service account" {
    name = field type.text { };
  };
  managed_directory = structure "managed directory" {
    path = field type.text { };
  };
  session_variable = structure "session variable" {
    separator = field (type.option type.text) { default = null; };
    name = field type.text { };
    value = field type.text { };
  };
  privileged_program = structure "privileged program" {
    path = field type.text { };
    source = field type.text { };
  };
  generation_entry = structure "generation entry" {
    name = field type.text { };
    path = field type.text { };
  };
  activation_phases = structure "activation phases" {
    preparation = list_field invocation;
    start = list_field invocation;
    transition = list_field invocation;
    home_activation = list_field invocation;
    completion = list_field invocation;
    provisioning = list_field invocation;
    boot = list_field invocation;
    signature = list_field invocation;
    rescue = list_field invocation;
    access = list_field invocation;
    release = list_field invocation;
  };
  manifest_record = manifest_entry: {
    instance_path = key_text manifest_entry.path;
    inherit (manifest_entry)
      adapter_name
      digest
      adapter_cost
      setting_costs
      ;
  };
in
{
  inherit manifest_record;
  directory_file = directory: name: source: {
    path = "${directory}/${name}";
    inherit source;
  };
  structures = {
    inherit
      account_record
      configuration_file
      managed_link
      managed_directory
      session_variable
      service_account
      privileged_program
      activation_phases
      generation_entry
      ;
  };
}

{
  module_system,
  process,
}:
let
  inherit (module_system) structure type;
  inherit (module_system.tree) key_text;
  inherit (structure) field list_field;
  inherit (process.structures) step;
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
  activation_steps = structure "activation steps" {
    preparation = list_field step;
    start = list_field step;
    transition = list_field step;
    completion = list_field step;
    provisioning = list_field step;
    boot = list_field step;
    signature = list_field step;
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
      activation_steps
      generation_entry
      ;
  };
}

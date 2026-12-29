{ core }:
let
  inherit (core.module_system) structure type;
  inherit (structure) field list_field;
  concepts = core.generation.structures;
  configuration_file = structure "configuration file" (
    concepts.configuration_file.fields
    // {
      mode = field type.text { default = "0644"; };
    }
  );
  managed_directory = structure "managed directory" (
    concepts.managed_directory.fields
    // {
      mode = field type.text { default = "0755"; };
    }
  );
  privileged_program = structure "privileged program" (
    concepts.privileged_program.fields
    // {
      mode = field type.text { default = "4755"; };
      capabilities = field (type.option type.text) { default = null; };
    }
  );
  account_record = structure "account record" (
    concepts.account_record.fields
    // {
      home = field type.text { };
      shell = field type.text { };
      identifier = field (type.option type.integer) { default = null; };
      password_file = field (type.option type.text) { default = null; };
      groups = list_field type.text;
    }
  );
  service_account = structure "service account" (
    concepts.service_account.fields
    // {
      home = field type.text { default = "/var/empty"; };
      groups = list_field type.text;
    }
  );
  membership = structure "membership" {
    group = field type.text { };
    account = field type.text { };
  };
  host_names = structure "host names" {
    sources = list_field type.text;
    tables = list_field type.text;
  };
  command_extension = structure "command extension" {
    programs = list_field type.derivation;
    variables = list_field concepts.session_variable;
  };
  activation_mount = structure "activation mount" {
    mount_point = field type.text { };
    invocations = list_field core.process.structures.invocation;
  };
  activation_work = structure "activation work" {
    accounts = list_field account_record;
    programs = list_field type.derivation;
    program_caches = list_field type.text;
    package_outputs = list_field type.text;
    links = list_field concepts.managed_link;
    graphical_session_programs = list_field type.text;
    directories = list_field managed_directory;
    groups = list_field type.text;
    session_variables = list_field concepts.session_variable;
    host_names = field host_names { default = { }; };
    privileged_programs = list_field privileged_program;
    service_accounts = list_field service_account;
    memberships = list_field membership;
    configuration_files = list_field configuration_file;
    phases = field concepts.activation_phases { default = { }; };
    mounts = list_field activation_mount;
    required_paths = list_field type.text;
    command = field command_extension { default = { }; };
  };
in
{
  inherit
    configuration_file
    managed_directory
    privileged_program
    account_record
    service_account
    membership
    host_names
    activation_mount
    activation_work
    command_extension
    ;
}

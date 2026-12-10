{ module_system, process }:
let
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  inherit (process.structures) step;
  early_modules = structure "early modules" {
    start = list_field type.text;
    demand = list_field type.text;
  };
  early_steps = structure "early steps" {
    console = list_field step;
    block_device = list_field step;
    resumption = list_field step;
    root = list_field step;
    devices = list_field step;
    completion = list_field step;
  };
  early_file = structure "early file" {
    path = field type.text { };
    source = field type.text { };
  };
  early_work = structure "early work" {
    modules = field early_modules { default = { }; };
    steps = field early_steps { default = { }; };
    contents = list_field type.text;
    files = list_field early_file;
    prepended_archives = list_field type.text;
    firmware = list_field type.text;
  };
  boot_work = structure "boot work" {
    early_files = list_field early_file;
    growths = list_field type.text;
    measured_programs = list_field type.text;
    firmware_entries = list_field type.text;
  };
  kernel_work = structure "kernel work" {
    parameters = list_field type.text;
    module_sets = list_field type.text;
    blacklisted_modules = list_field type.text;
    tunables = field (type.map type.text) { default = { }; };
  };
in
{
  structures = {
    work = {
      early = early_work;
      boot = boot_work;
      kernel = kernel_work;
    };
    inherit early_file;
  };
}

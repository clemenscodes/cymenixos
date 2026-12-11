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
  file_system_identity = structure "file system identity" {
    kind = field (type.enumeration [
      "uuid"
      "label"
    ]) { };
    value = field type.text { };
  };
  boot_file_system = structure "boot file system" {
    mount_point = field type.text { };
    root = field type.text { default = ""; };
    mount_plan = field (type.enumeration [
      "start"
      "initramfs"
    ]) { default = "start"; };
    firmware_drivers = field (type.option (type.list type.text)) {
      default = null;
    };
    entries = field (type.map type.text) { default = { }; };
    boot_device = field (type.option type.text) { default = null; };
    identity = field (type.option file_system_identity) { default = null; };
  };
  boot_work = structure "boot work" {
    early_files = list_field early_file;
    growths = list_field type.text;
    measured_programs = list_field type.text;
    firmware_entries = list_field type.text;
    file_systems = list_field boot_file_system;
  };
  module_set = structure "module set" {
    path = list_field type.text;
    patches = list_field type.derivation;
  };
  module_work = structure "kernel module work" {
    sets = list_field module_set;
    start = list_field type.text;
    refusals = list_field type.text;
    configuration = list_field type.text;
  };
  kernel_work = structure "kernel work" {
    parameters = list_field type.text;
    modules = field module_work { default = { }; };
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

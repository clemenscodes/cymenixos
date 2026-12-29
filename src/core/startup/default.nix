{ module_system, process }:
let
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  inherit (process.structures) invocation;
  early_modules = structure "early modules" {
    start = list_field type.text;
    demand = list_field type.text;
  };
  block_device_work = structure "block device work" {
    location = list_field type.text;
    stage = field (type.enumeration [
      "presence"
      "opening"
      "assembly"
    ]) { };
    invocations = list_field invocation;
  };
  early_phases = structure "early phases" {
    console = list_field invocation;
    devices = list_field invocation;
    block_device = list_field block_device_work;
    resumption = list_field invocation;
    root = list_field invocation;
    mounts = list_field invocation;
    persistence = list_field invocation;
    completion = list_field invocation;
  };
  early_file = structure "early file" {
    path = field type.text { };
    source = field type.text { };
  };
  early_work = structure "early work" {
    modules = field early_modules { default = { }; };
    phases = field early_phases { default = { }; };
    mount_points = list_field type.text;
    required_paths = list_field type.text;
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
  early_kernel = structure "early kernel" {
    options = list_field type.text;
    integrations = list_field type.text;
    inputs = list_field type.derivation;
  };
  early_layer = structure "early layer" {
    opening = field type.text { };
    closing = field (type.option type.text) { default = null; };
    programs = list_field type.text;
    kernel = field early_kernel { default = { }; };
  };
  measured_program = structure "measured program" {
    sealing = field type.text { };
    verification = field (type.option type.text) { default = null; };
  };
  boot_file_system = structure "boot file system" {
    mount_point = field type.text { };
    root = field type.text { default = ""; };
    mount_stage = field (type.enumeration [
      "start"
      "initramfs"
    ]) { default = "start"; };
    firmware_drivers = field (type.option (type.list type.text)) {
      default = null;
    };
    entries = field (type.map type.text) { default = { }; };
    boot_device = field (type.option type.text) { default = null; };
    identity = field (type.option file_system_identity) { default = null; };
    layers = list_field early_layer;
    early_mount = field (type.option early_layer) { default = null; };
  };
  boot_work = structure "boot work" {
    early_files = list_field early_file;
    growths = list_field type.text;
    measured_programs = list_field measured_program;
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
  kernel_marker = module_system.marker "startup.kernel";
in
{
  inherit kernel_marker;
  structures = {
    work = {
      early = early_work;
      boot = boot_work;
      kernel = kernel_work;
    };
    inherit
      early_file
      early_kernel
      early_layer
      block_device_work
      ;
  };
}

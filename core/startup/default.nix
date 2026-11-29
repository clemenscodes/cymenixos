{
  module_system,
  authority,
  process,
}: let
  inherit (module_system) cost port structure type;
  early_work = structure.closed "early work" {
    modules = structure.field (type.list type.text) {default = [];};
    steps = structure.field (type.list process.structures.step) {default = [];};
  };
  kernel_parameters = structure.closed "kernel parameters" {
    parameters = structure.field (type.list type.text) {default = [];};
  };
  kernel = port {
    name = "startup.kernel";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
    reception = kernel_parameters;
    interface = structure.closed "kernel interface" {
      image = structure.field type.text {};
      modules = structure.field type.derivation {};
      version = structure.field type.text {};
      parameters = structure.field (type.list type.text) {};
    };
  };
  initramfs = port {
    name = "startup.initramfs";
    adapter_cost = cost.reboot;
    markers = [authority.machine_marker];
    dependencies = {kernel = type.adapter kernel;};
    reception = early_work;
    interface = structure.closed "initramfs interface" {
      image = structure.field type.text {};
    };
  };
  bootloader = port {
    name = "startup.bootloader";
    adapter_cost = cost.migration;
    markers = [authority.machine_marker];
    settings = structure.closed "bootloader settings" {
      menu_timeout = structure.field type.integer {default = 5;};
      boot_directory = structure.field type.text {default = "/boot/cymenixos";};
      boot_mount_point = structure.field type.text {default = "/";};
    };
    interface = structure.closed "bootloader interface" {
      menu_path = structure.field type.text {};
      menu_header = structure.field type.text {};
      entry_template = structure.field type.text {};
      boot_directory = structure.field type.text {};
      boot_mount_point = structure.field type.text {};
    };
  };
  startup = structure.closed "startup" {
    bootloader = structure.field (type.option (type.adapter bootloader)) {default = null;};
    kernel = structure.field (type.adapter kernel) {};
    initramfs = structure.field (type.adapter initramfs) {};
  };
in {
  ports = {inherit kernel initramfs bootloader;};
  structures = {inherit early_work kernel_parameters startup;};
  extension.fields.startup = structure.field (type.option startup) {default = null;};
}

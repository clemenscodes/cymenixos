{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    structure
    type
    ;
  inherit (structure) field;
  menu_settings = structure "bootloader menu" {
    timeout = field type.integer { default = 5; };
  };
  file_settings = structure "bootloader files" {
    directory = field type.text { default = "/boot/cymenixos"; };
    mount_point = field type.text { default = "/"; };
    retention = field (type.option type.integer) { default = 3; };
  };
  menu_environment = structure "bootloader menu environment" {
    path = field type.text { };
    template = field type.text { };
    size = field type.integer { };
    filler = field type.text { };
  };
  menu_firmware = structure "bootloader menu firmware" {
    entry_template = field type.text { };
    flavors = field (type.map type.integer) { };
    list_path = field type.text { };
  };
  menu_interface = structure "bootloader menu interface" {
    path = field type.text { };
    header = field type.text { };
    entry_template = field type.text { };
    group_template = field (type.option type.text) { default = null; };
    selection_template = field (type.option type.text) { default = null; };
    environment = field (type.option menu_environment) { default = null; };
    firmware = field (type.option menu_firmware) { default = null; };
  };
  file_interface = structure "bootloader files interface" {
    directory = field type.text { };
    mount_point = field type.text { };
    retention = field (type.option type.integer) { default = null; };
    growths = field (type.list type.text) { default = [ ]; };
  };
  early_archive_interface = structure "bootloader early archive" {
    path = field type.text { };
    writer = field type.text { };
  };
  disk_code = structure "bootloader disk code" {
    tool = field type.text { };
    pool = field type.text { };
    partition = field (type.option type.text) { default = null; };
  };
  system_code = structure "bootloader system code" {
    tree = field type.text { };
    pool = field type.text { };
    partition = field type.text { };
    mount_point = field type.text { };
  };
  installation_interface = structure "bootloader installation" {
    disk = field (type.option disk_code) { default = null; };
    optical_disc = field (type.option type.text) { default = null; };
    efi_system = field (type.option system_code) { default = null; };
    boot_tree = field (type.option type.text) { default = null; };
  };
in
port {
  adapters = cardinality.required;
  adapter_cost = cost.migration;
  markers = [ cymenixos.authority.machine_marker ];
  reception.structure = cymenixos.startup.structures.work.boot;
  settings = structure "bootloader" {
    menu = field menu_settings { default = { }; };
    files = field file_settings { default = { }; };
  };
  interface = structure "bootloader interface" {
    menu = field menu_interface { };
    files = field file_interface { };
    installation = field installation_interface { default = { }; };
    formats = field (type.list type.text) { default = [ ]; };
    early_archive = field (type.option early_archive_interface) {
      default = null;
    };
    firmware_selections = field (type.map type.text) { default = { }; };
    efi_signature = field (type.option type.text) { default = null; };
  };
}

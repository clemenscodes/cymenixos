{
  core,
  applications,
  generation,
  services,
  permission,
  security,
  shell,
  desktop,
  secrets,
  storage,
}:
let
  inherit (builtins)
    concatMap
    elemAt
    genList
    length
    match
    ;
  inherit (core) error;
  inherit (core.module_system) structure type;
  inherit (structure) field list_field;
  inherit (core.process.structures) invocation;
  inherit (core.storage.structures)
    disk_location
    encrypted_location
    partition_location
    ;
  inherit (desktop) control_protocols;
  inherit (storage) persisted_directory persisted_file;
  inherit (generation)
    configuration_file
    managed_directory
    privileged_program
    ;
  inherit (core.generation.structures) managed_link session_variable;
  session_service = structure "session bus service" {
    name = field type.text { };
    invocation = field invocation { };
  };
  session_work = structure "session bus work" {
    services = list_field session_service;
  };
  bus = structure "message bus work" (
    services.bus_work.fields
    // {
      session = field session_work { default = { }; };
    }
  );
  home_session = structure "home session" {
    variables = list_field session_variable;
    environment_path = field (type.option type.text) { default = null; };
    inherit (core.services.structures.work.account.fields) services;
  };
  home_persistence = structure "home persistence" {
    directories = list_field type.text;
    files = list_field type.text;
  };
  probe = structure "probe" {
    name = field type.text { };
    invocation = field invocation { };
    expectation = field type.text { };
    readiness = field type.boolean { default = false; };
    repetition = field type.boolean { default = true; };
  };
  probes = structure "probes work" {
    probes = list_field probe;
  };
  emulated_input = structure "emulated input" {
    prompt = field type.text { };
    text = field type.text { };
  };
  emulated_rescue = structure "emulated rescue" {
    inputs = list_field emulated_input;
    reports = list_field type.text;
  };
  emulated_refusal = structure "emulated refusal" {
    settings = field type.opaque { default = { }; };
  };
  emulation = structure "emulation work" {
    settings = field type.opaque { default = { }; };
    removal = field type.boolean { default = false; };
    passphrase_prompts = list_field type.text;
    refusal_reports = list_field type.text;
    firmware_image = field (type.option type.text) { default = null; };
    refusal = field (type.option emulated_refusal) { default = null; };
    rescue = field (type.option emulated_rescue) { default = null; };
  };
  home = structure "home" {
    programs = list_field type.derivation;
    files = list_field configuration_file;
    links = list_field managed_link;
    directories = list_field managed_directory;
    session = field home_session { default = { }; };
    activation = list_field invocation;
    persistence = field home_persistence { default = { }; };
    secrets = list_field secrets.offer;
    probes = list_field probe;
  };
  address_pattern = "[0-9a-f]{4}:[0-9a-f]{2}:[0-9a-f]{2}[.][0-7]";
  publications =
    entries:
    let
      publication = index: {
        inherit index;
        entry = elemAt entries index;
      };
    in
    genList publication (length entries);
  device_errors =
    path: publication:
    let
      address = publication.entry;
      address_conformity = match address_pattern address != null;
      address_error = error.mismatch.type {
        path = path ++ [
          "devices"
          publication.index
        ];
        expectation = "the bus address of a device, such as 0000:03:00.0";
        finding = "the text ${address}";
      };
    in
    if address_conformity then [ ] else [ address_error ];
  argument_errors =
    path: moment: publication:
    let
      argument_error = error.mismatch.type {
        path = path ++ [
          moment
          "arguments"
          publication.index
        ];
        expectation = "a text";
        finding = "a parameter of the kernel";
      };
    in
    if publication.entry.variant == "text" then [ ] else [ argument_error ];
  moment_errors =
    path: value: moment:
    let
      moment_invocation = value.${moment} or null;
      arguments = moment_invocation.arguments or [ ];
    in
    concatMap (argument_errors path moment) (publications arguments);
  hook_errors =
    { value, path, ... }:
    let
      devices = value.devices or [ ];
      moments = [
        "start"
        "stop"
      ];
    in
    concatMap (device_errors path) (publications devices)
    ++ concatMap (moment_errors path value) moments;
  hook = structure.specification (structure "hypervisor hook" {
    name = field type.text { };
    devices = list_field type.text;
    start = field (type.option invocation) { default = null; };
    stop = field (type.option invocation) { default = null; };
  }) { errors = hook_errors; };
  token_arrival = structure "hardware token arrival" {
    programs = list_field type.text;
  };
  token_passphrase = structure "hardware token passphrase" {
    prompts = list_field type.text;
  };
  portal_backend = structure "portal backend" {
    package = field type.derivation { };
    name = field type.text { };
    desktop = field (type.option type.text) { default = null; };
    interfaces = list_field type.text;
  };
  audio_socket = structure "audio socket" {
    protocol = field (type.enumeration [ "pulseaudio" ]) { };
    path = field type.text { };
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
  boot_menu = structure "bootloader menu" {
    path = field type.text { };
    header = field type.text { };
    entry_template = field type.text { };
    group_template = field (type.option type.text) { default = null; };
    selection_template = field (type.option type.text) { default = null; };
    environment = field (type.option menu_environment) { default = null; };
    firmware = field (type.option menu_firmware) { default = null; };
  };
  boot_files = structure "bootloader files" {
    directory = field type.text { };
    mount_point = field type.text { };
    retention = field (type.option type.integer) { default = null; };
    growths = field (type.list type.text) { default = [ ]; };
  };
  early_archive = structure "bootloader early archive" {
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
  payload = structure "bootloader payload" {
    kernel = field type.text { };
    initramfs = field type.text { };
    command_line = field type.text { };
  };
  installation = structure "bootloader installation" {
    disk = field (type.option disk_code) { default = null; };
    optical_disc = field (type.option type.text) { default = null; };
    efi_system = field (type.option system_code) { default = null; };
    boot_tree = field (type.option type.text) { default = null; };
  };
  userland_login = structure "userland login" {
    default_path = field type.text { };
    paths = list_field type.text;
  };
  userland_shell = structure "userland shell" {
    program = field type.text { };
    login = field userland_login { };
    refusal = field type.text { };
  };
  userland_commands = structure "userland commands" {
    memory_mount = field invocation { };
    directory_creation = field invocation { };
  };
in
{
  root = generation.activation_work;
  services = core.services.structures.work.system;
  early = core.startup.structures.work.early;
  drivers = core.startup.structures.work.kernel;
  devices = services.device_work;
  inherit bus;
  notifications = structure "notifications work" {
    inherit (core.desktop.structures.notification_service.fields) sender;
  };
  secrets = structure "secrets work" {
    secrets = list_field secrets.offer;
  };
  authorization = permission.work;
  authentication = security.authentication.work;
  firewall = core.network.structures.firewall.work;
  persistence = structure "persistence work" {
    directories = list_field persisted_directory;
    files = list_field persisted_file;
  };
  inherit home probes emulation;
  boot = core.startup.structures.work.boot;
  unlocking = structure "unlocking work" {
    locations = list_field encrypted_location;
  };
  tasks = structure "task scheduler work" {
    tasks = list_field core.services.structures.task;
  };
  portals = structure "portals work" {
    backends = list_field portal_backend;
  };
  shells = structure "shells work" {
    terminal_variables = list_field type.text;
  };
  name_service = structure "name service cache work" {
    modules = list_field type.derivation;
  };
  account_services = core.services.structures.work.account;
  hypervisor = structure "hypervisor work" {
    hooks = list_field hook;
  };
  tokens = structure "hardware token work" {
    arrival = field token_arrival { default = { }; };
    passphrase = field token_passphrase { default = { }; };
  };
  shell = structure "shell work" {
    initialization = field shell.initialization { default = { }; };
  };
  desktop = structure "desktop work" {
    control_protocols = list_field control_protocols;
    terminals = list_field applications.application;
  };
  audio = structure "audio work" {
    socket = field audio_socket { };
    protocols = list_field (
      type.enumeration [
        "pipewire"
        "pulseaudio"
      ]
    );
  };
  bootloader = structure "bootloader work" {
    phases = field core.generation.structures.activation_phases {
      default = { };
    };
    menu = field boot_menu { };
    files = field boot_files { };
    installation = field installation { default = { }; };
    formats = field (type.list type.text) { default = [ ]; };
    pool_compatibilities = field (type.map type.text) { default = { }; };
    early_archive = field (type.option early_archive) { default = null; };
    firmware_selections = field (type.map type.text) { default = { }; };
    efi_signature = field (type.option type.text) { default = null; };
    card_signature = field type.boolean { default = false; };
    payload = field (type.option payload) { default = null; };
  };
  boot_partitions = structure "boot partitions work" {
    efi_system = field (type.option partition_location) { default = null; };
    bios_boot = field (type.option disk_location) { default = null; };
  };
  userland = structure "userland work" {
    shell = field userland_shell { };
    packages = list_field type.derivation;
    privileged_programs = list_field privileged_program;
    configuration_files = list_field configuration_file;
    commands = field userland_commands { };
  };
  initramfs = structure "initramfs work" {
    modules = field type.text { };
  };
  kernel = structure "kernel work" {
    modules = field type.derivation { };
  };
  logging = structure "logging work" {
    directory = field type.text { };
  };
  login = structure "login work" {
    device_marker = field (type.option type.text) { default = null; };
    runtime_directory_creation = field type.boolean { default = false; };
  };
  applications = applications.application;
  locale = structure "locale work" {
    session_variables = list_field session_variable;
  };
  elevation = structure "elevation work" {
    identifier_variable = field type.text { };
  };
  sealed_keys = structure "sealed keys work" {
    keyring_prefix = field type.text { };
    recipients = list_field type.text;
  };
  name_resolution = structure "name resolution work" {
    resolvconf_program = field type.text { };
  };
  keyring = structure "keyring work" {
    protocol = field (type.enumeration [ "secret_service" ]) { };
  };
}

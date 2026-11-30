{
  core,
  platform,
  ports,
  ...
}:
let
  inherit (core.module_system)
    cost
    port
    structure
    type
    ;
  inherit (structure) field list_field;
  inherit (ports.flavors)
    applications
    appearance
    input
    session
    ;
  display_protocols = type.enumeration [
    "wayland"
    "x11"
  ];
  chord = structure "desktop chord" {
    modifiers = list_field type.text;
    key = field type.text { };
  };
  repetitions = type.enumeration [
    "single_activation"
    "repeated_activation"
  ];
  validities = type.enumeration [
    "lock_exclusion"
    "lock_inclusion"
  ];
  key_binding = structure "desktop key binding" {
    chord = field chord { };
    command = field type.text { };
    repetition = field repetitions { default = "single_activation"; };
    validity = field validities { default = "lock_exclusion"; };
  };
  lid = structure "desktop lid" {
    display = field (type.option type.text) { default = null; };
  };
  key_bindings = list_field key_binding;
in
port {
  adapter_cost = cost.activation;
  markers = [ core.authority.account_marker ];
  dependencies = {
    lock = type.option (type.adapter session.desktop.lock.screen);
    directories = type.adapter applications.files.directories;
    keyboard = type.adapter input.keyboard;
    pointer = type.option (type.adapter input.pointer);
    cursor = type.option (type.adapter appearance.cursor);
    theme = type.option (type.adapter appearance.theme);
  };
  settings = structure "desktop" {
    inherit key_bindings;
    start_commands = list_field type.text;
    lid = field lid { default = { }; };
    appearance = field core.appearance.structures.exception { default = { }; };
  };
  reception.structure = structure "desktop reception" { inherit key_bindings; };
  interface = structure "desktop interface" {
    application = field platform.structures.applications.application { };
    display_protocol = field display_protocols { };
  };
}

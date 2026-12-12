{ cymenixos, ... }:
let
  inherit (cymenixos)
    cardinality
    cost
    port
    ports
    structure
    type
    ;
  inherit (structure) field list_field option_field;
  inherit (cymenixos.process.structures) duration;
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
  inherit (cymenixos.desktop.structures) chord key_binding;
  compositor_chord = structure "desktop compositor chord" (
    chord.fields // { inherit (key_binding.fields) repetition; }
  );
  chord_option = option_field compositor_chord;
  chord_directions = structure "desktop chord directions" {
    left = chord_option;
    right = chord_option;
    up = chord_option;
    down = chord_option;
  };
  chord_neighbours = structure "desktop chord neighbours" {
    previous = chord_option;
    next = chord_option;
  };
  window_chords = structure "desktop window chords" {
    fullscreen = chord_option;
    closure = chord_option;
    floating = chord_option;
    promotion = chord_option;
    movement = field chord_directions { default = { }; };
    resizing = field chord_directions { default = { }; };
  };
  workspace_neighbour_chords = structure "desktop workspace neighbour chords" {
    focus = field chord_neighbours { default = { }; };
    movement = field chord_neighbours { default = { }; };
    wheel = field chord_neighbours { default = { }; };
  };
  workspace_chords = structure "desktop workspace chords" {
    focus = list_field compositor_chord;
    movement = list_field compositor_chord;
    neighbours = field workspace_neighbour_chords { default = { }; };
  };
  pointer_chords = structure "desktop pointer chords" {
    dragging = chord_option;
    resizing = chord_option;
  };
  session_chords = structure "desktop session chords" {
    reload = chord_option;
    exit = chord_option;
  };
  chords = structure "desktop chords" {
    window = field window_chords { default = { }; };
    focus = field chord_directions { default = { }; };
    workspace = field workspace_chords { default = { }; };
    pointer = field pointer_chords { default = { }; };
    session = field session_chords { default = { }; };
    passthrough = chord_option;
    scratchpad = chord_option;
    wallpaper = chord_option;
  };
  integer_option = option_field type.integer;
  arrangements = type.enumeration [
    "master_arrangement"
    "dwindle_arrangement"
  ];
  gaps = structure "desktop gaps" {
    inner = integer_option;
    outer = integer_option;
  };
  layout = structure "desktop layout" {
    arrangement = option_field arrangements;
    gaps = field gaps { default = { }; };
  };
  border = structure "desktop border" {
    size = integer_option;
  };
  decoration = structure "desktop decoration" {
    border = field border { default = { }; };
    rounding = integer_option;
  };
  pointer_focuses = type.enumeration [
    "pointer_independence"
    "pointer_following"
  ];
  focus = structure "desktop focus" {
    pointer = option_field pointer_focuses;
  };
  wake_event = type.enumeration [
    "key_press"
    "pointer_motion"
  ];
  display = structure "desktop display" {
    wake_events = list_field wake_event;
  };
  resizing = structure "desktop window resizing" {
    step = integer_option;
  };
  window = structure "desktop window" {
    resizing = field resizing { default = { }; };
  };
  rotation = structure "desktop wallpaper rotation" {
    interval = field duration { };
  };
  wallpapers = structure "desktop wallpapers" {
    collection = option_field type.derivation;
    rotation = option_field rotation;
  };
  lid = structure "desktop lid" {
    display = option_field type.text;
  };
  display_power = structure "desktop display power" {
    deactivation = field type.text { };
    activation = field type.text { };
  };
  display_interface = structure "desktop display interface" {
    power = option_field display_power;
  };
  window_arrangements = type.enumeration [
    "tiled_window"
    "floating_window"
  ];
  window_positions = type.enumeration [
    "free_position"
    "centered_position"
  ];
  window_rule = structure "desktop window rule" {
    class = field type.text { };
    arrangement = field window_arrangements { default = "tiled_window"; };
    position = field window_positions { default = "free_position"; };
    opacity = option_field type.text;
  };
  key_bindings = list_field key_binding;
  start_commands = list_field type.text;
  window_rules = list_field window_rule;
in
port {
  adapters = cardinality.optional;
  adapter_cost = cost.activation;
  markers = [ cymenixos.authority.account_marker ];
  dependencies = {
    lock = type.option (type.adapter session.desktop.lock.screen);
    directories = type.adapter applications.files.directories;
    keyboard = type.adapter input.keyboard;
    pointer = type.option (type.adapter input.pointer);
    cursor = type.option (type.adapter appearance.cursor);
    theme = type.option (type.adapter appearance.theme);
    fonts.text = type.option (type.adapter appearance.fonts.text);
    terminals = type.map (type.adapter applications.terminal);
  };
  settings = structure "desktop" {
    inherit key_bindings start_commands window_rules;
    chords = field chords { default = { }; };
    layout = field layout { default = { }; };
    decoration = field decoration { default = { }; };
    focus = field focus { default = { }; };
    display = field display { default = { }; };
    window = field window { default = { }; };
    lid = field lid { default = { }; };
    wallpapers = field wallpapers { default = { }; };
    appearance = field cymenixos.appearance.structures.exception { default = { }; };
    input = field cymenixos.input.structures.exception { default = { }; };
  };
  reception.structure = structure "desktop reception" {
    inherit key_bindings start_commands window_rules;
  };
  interface = structure "desktop interface" {
    application = field cymenixos.linux.structures.applications.application { };
    display_protocol = field display_protocols { };
    display = field display_interface { default = { }; };
  };
}

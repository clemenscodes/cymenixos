{ module_system, process }:
let
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  inherit (process.structures) duration;
  chord = structure "desktop chord" {
    modifiers = list_field type.text;
    key = field type.text { };
  };
  key_binding = structure "desktop key binding" {
    chord = field chord { };
    command = field type.text { };
    repetition = field type.boolean { default = false; };
    lock_validity = field type.boolean { default = false; };
  };
  position = structure "notifications position" {
    horizontal_alignment = field (type.enumeration [
      "left"
      "center"
      "right"
    ]) { default = "right"; };
    vertical_alignment = field (type.enumeration [
      "top"
      "center"
      "bottom"
    ]) { default = "top"; };
  };
  expiry = structure "notifications expiry" {
    low_urgency = field (type.option duration) { default.milliseconds = 5000; };
    normal_urgency = field (type.option duration) { default.milliseconds = 10000; };
    critical_urgency = field (type.option duration) { default = null; };
  };
  popup = structure "notifications popup" {
    width = field type.integer { default = 500; };
  };
  notifications = structure "notifications" {
    position = field position { default = { }; };
    expiry = field expiry { default = { }; };
    popup = field popup { default = { }; };
    transition = field duration { default.milliseconds = 200; };
  };
  notification_service = structure "notification service" {
    sender = field type.text { };
  };
  window_arrangements = type.enumeration [
    "tiled_window"
    "floating_window"
  ];
  window_rule = structure "desktop window rule" {
    class = field type.text { };
    arrangement = field window_arrangements { default = "tiled_window"; };
    centering = field type.boolean { default = false; };
    opacity = field (type.option type.text) { default = null; };
  };
in
{
  structures = {
    inherit
      chord
      key_binding
      notifications
      notification_service
      window_rule
      ;
  };
}

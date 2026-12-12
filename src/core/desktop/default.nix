{ module_system, process }:
let
  inherit (module_system) structure type;
  inherit (structure) field list_field;
  inherit (process.structures) duration;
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
  position = structure "notifications position" {
    horizontal = field (type.enumeration [
      "left"
      "center"
      "right"
    ]) { default = "right"; };
    vertical = field (type.enumeration [
      "top"
      "center"
      "bottom"
    ]) { default = "top"; };
  };
  expiry = structure "notifications expiry" {
    low = field (type.option duration) { default.milliseconds = 5000; };
    normal = field (type.option duration) { default.milliseconds = 10000; };
    critical = field (type.option duration) { default = null; };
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
in
{
  structures = {
    inherit
      chord
      key_binding
      notifications
      notification_service
      ;
  };
}

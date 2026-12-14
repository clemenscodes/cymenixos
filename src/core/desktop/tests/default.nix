{ core }:
let
  inherit (core.desktop.structures)
    chord
    key_binding
    notifications
    notification_service
    ;
  inherit (core.module_system) filling type;
  error_variant = stated_error: stated_error.variant;
  service_errors =
    value:
    map error_variant (
      type.errors {
        type = notification_service;
        inherit value;
      }
    );
in
[
  {
    name = "a chord without modifiers is its key alone";
    outcome = filling {
      type = chord;
      value.key = "F12";
    };
    expectation = {
      modifiers = [ ];
      key = "F12";
    };
  }
  {
    name = "a key binding runs once and never while the session is locked unless it states so";
    outcome =
      (filling {
        type = key_binding;
        value = {
          chord.key = "F12";
          command = "true";
        };
      }).repetition;
    expectation = false;
  }
  {
    name = "notifications appear at the top right and a critical one never expires by default";
    outcome =
      let
        filled = filling {
          type = notifications;
          value = { };
        };
      in
      {
        inherit (filled) position;
        inherit (filled.expiry) critical_urgency;
      };
    expectation = {
      position = {
        horizontal_alignment = "right";
        vertical_alignment = "top";
      };
      critical_urgency = null;
    };
  }
  {
    name = "a notification service names the program that sends to it";
    outcome = service_errors { sender = "/bin/notify-send"; };
    expectation = [ ];
  }
  {
    name = "a notification service without a sender is no service";
    outcome = service_errors { };
    expectation = [ "field_absence" ];
  }
]

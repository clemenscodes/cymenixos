{ core, platform }:
let
  inherit (platform.structures.desktop)
    control_protocols
    control_protocol_errors
    ;
  protocol_errors =
    control_protocol: requirements:
    map error_variant (control_protocol_errors {
      inherit control_protocol requirements;
    });
  error_variant = stated_error: stated_error.variant;
  inherit (core.module_system) type;
in
[
  {
    name = "a desktop that speaks the control protocol its roles require has no error";
    outcome = protocol_errors "hyprland_socket" [
      "hyprland_socket"
      "hyprland_socket"
    ];
    expectation = [ ];
  }
  {
    name = "a desktop without the control protocol a role requires refuses it once";
    outcome = protocol_errors null [
      "hyprland_socket"
      "hyprland_socket"
    ];
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a desktop whose roles require no control protocol needs none";
    outcome = protocol_errors null [ ];
    expectation = [ ];
  }
  {
    name = "the control protocol of a desktop of Linux is the socket of hyprland";
    outcome = control_protocols.names;
    expectation = [ "hyprland_socket" ];
  }
  {
    name = "a control protocol that Linux does not know is refused";
    outcome = map error_variant (
      type.errors {
        type = control_protocols;
        value = "sway_socket";
      }
    );
    expectation = [ "type_mismatch" ];
  }
]

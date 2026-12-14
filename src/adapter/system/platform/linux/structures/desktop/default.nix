{ core }:
let
  inherit (builtins) attrNames filter groupBy;
  inherit (core.module_system) error type;
  control_protocols = type.enumeration [ "hyprland_socket" ];
  protocol_text =
    protocol: if protocol == null then "no control protocol" else protocol;
  control_protocol_errors =
    { control_protocol, requirements }:
    let
      required_protocols = attrNames (groupBy (protocol: protocol) requirements);
      protocol_absence = protocol: protocol != control_protocol;
      absence_error =
        protocol:
        error.mismatch.type {
          path = [ "control_protocol" ];
          expectation = "the control protocol ${protocol} that a role of the desktop requires";
          finding = protocol_text control_protocol;
        };
    in
    map absence_error (filter protocol_absence required_protocols);
in
{
  inherit control_protocols control_protocol_errors;
}

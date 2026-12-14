{ module_system, error }:
let
  inherit (builtins) elem;
  inherit (module_system) structure type;
  inherit (structure) field list_field specification;
  admission = structure "authentication admission" {
    rule = field (type.enumeration [
      "password"
      "refusal"
      "passage"
    ]) { default = "password"; };
    accounts = field (type.option (type.list type.text)) { default = null; };
  };
  purpose_names = [
    "console_login"
    "display_login"
    "remote_login"
    "screen_unlock"
    "elevation"
    "confirmation"
    "account_change"
  ];
  purpose = type.enumeration purpose_names;
  service = structure "authentication service" {
    name = field type.text { };
    purpose = field (type.option purpose) { default = null; };
    admission = field admission { default = { }; };
    session = field (type.option (type.enumeration [ "login" ])) {
      default = "login";
    };
    machine_authority = field (type.enumeration [
      "authentication"
      "passage"
    ]) { default = "authentication"; };
    empty_password = field type.boolean { default = false; };
    login_record = field type.boolean { default = false; };
    factor_combination = field (type.enumeration [
      "alternative"
      "conjunction"
    ]) { default = "alternative"; };
  };
  factor = structure "authentication factor" {
    purposes = list_field purpose;
  };
  participant_kinds = [
    "keyring"
    "runtime_directory"
    "session_environment"
    "session_registration"
  ];
  phase_kinds = [ "keyring" ];
  phase_errors =
    { value, path, ... }:
    let
      inherit (value) kind;
      phase = value.phase or null;
      phase_presence = phase != null;
      phase_requirement_presence = elem kind phase_kinds;
      field_arguments = {
        path = path ++ [ "phase" ];
        structure_name = "authentication participant";
        variant_name = kind;
      };
      absence_error = error.absence.variant_field field_arguments;
      excess_error = error.excess.variant_field field_arguments;
    in
    if phase_requirement_presence && !phase_presence then
      [ absence_error ]
    else if !phase_requirement_presence && phase_presence then
      [ excess_error ]
    else
      [ ];
  plain_participant = structure "authentication participant" {
    kind = field (type.enumeration participant_kinds) { };
    phase = field (type.option (
      type.enumeration [
        "authentication"
        "credential_change"
        "session"
      ]
    )) { default = null; };
    purposes = list_field purpose;
  };
  participant = specification plain_participant { errors = phase_errors; };
  authentication_work = structure "authentication work" {
    services = list_field service;
    factors = list_field factor;
    participants = list_field participant;
  };
in
{
  structures = {
    authentication = {
      inherit
        admission
        purpose
        service
        factor
        participant
        ;
      work = authentication_work;
    };
  };
}

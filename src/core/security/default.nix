{ module_system, error }:
let
  inherit (builtins)
    attrNames
    elem
    filter
    mapAttrs
    ;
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
  service = structure "authentication service" {
    name = field type.text { };
    admission = field admission { default = { }; };
    session = field (type.option (type.enumeration [ "login" ])) {
      default = "login";
    };
    machine_authority = field (type.enumeration [
      "authentication"
      "passage"
    ]) { default = "authentication"; };
    empty_password = field (type.enumeration [
      "refusal"
      "acceptance"
    ]) { default = "refusal"; };
    login_record = field (type.enumeration [
      "omission"
      "retention"
    ]) { default = "omission"; };
    factor_combination = field (type.enumeration [
      "alternative"
      "conjunction"
    ]) { default = "alternative"; };
  };
  verification_requirement = field (type.option (
    type.enumeration [
      "requirement"
      "omission"
    ]
  )) { default = null; };
  u2f_verification = structure "u2f verification" {
    pin = verification_requirement;
    user = verification_requirement;
  };
  u2f_factor = structure "u2f factor" {
    key_file = field type.text { };
    cue = field (type.enumeration [
      "omission"
      "display"
    ]) { default = "omission"; };
    verification = field u2f_verification { default = { }; };
    origin = field (type.option type.text) { default = null; };
    unregistered_account = field (type.enumeration [
      "refusal"
      "passage"
    ]) { default = "refusal"; };
  };
  yubico_otp_client = structure "yubico otp client" {
    identifier = field type.text { };
    key_file = field type.text { };
    servers = list_field type.text;
  };
  yubico_otp_errors =
    { value, path, ... }:
    let
      mode = value.mode or "client";
      client = value.client or null;
      field_arguments = {
        path = path ++ [ "client" ];
        structure_name = "yubico otp factor";
        variant_name = mode;
      };
      client_mode = mode == "client";
      client_presence = client != null;
    in
    if client_mode && !client_presence then
      [ (error.absence.variant_field field_arguments) ]
    else if !client_mode && client_presence then
      [ (error.excess.variant_field field_arguments) ]
    else
      [ ];
  plain_yubico_otp_factor = structure "yubico otp factor" {
    mode = field (type.enumeration [
      "client"
      "challenge_response"
    ]) { default = "client"; };
    client = field (type.option yubico_otp_client) { default = null; };
  };
  yubico_otp_factor = specification plain_yubico_otp_factor {
    errors = yubico_otp_errors;
  };
  factor_kinds = {
    u2f = u2f_factor;
    yubico_otp = yubico_otp_factor;
  };
  keyring_participant = structure "keyring participant" { };
  runtime_directory_participant = structure "runtime directory participant" { };
  session_environment_participant = structure "session environment participant" {
    file = field type.text { };
  };
  session_registration_participant =
    structure "session registration participant"
      { };
  participant_kinds = {
    keyring = keyring_participant;
    runtime_directory = runtime_directory_participant;
    session_environment = session_environment_participant;
    session_registration = session_registration_participant;
  };
  phase_kinds = [ "keyring" ];
  kind_field =
    _: kind_structure: field (type.option kind_structure) { default = null; };
  kind_settings = name: kinds: structure name (mapAttrs kind_field kinds);
  kind_errors =
    structure_name:
    { value, path, ... }:
    let
      inherit (value) kind;
      kinds = value.kinds or { };
      settings_presence = name: (kinds.${name} or null) != null;
      foreign_presence = name: name != kind && settings_presence name;
      foreign_names = filter foreign_presence (attrNames kinds);
      field_arguments = name: {
        path = path ++ [
          "kinds"
          name
        ];
        inherit structure_name;
        variant_name = kind;
      };
      absence_error = error.absence.variant_field (field_arguments kind);
      absence_errors = if settings_presence kind then [ ] else [ absence_error ];
      foreign_error = name: error.excess.variant_field (field_arguments name);
    in
    absence_errors ++ map foreign_error foreign_names;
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
  factor_kind_settings = kind_settings "authentication factor kinds" factor_kinds;
  participant_kind_settings = kind_settings "authentication participant kinds" participant_kinds;
  plain_factor_structure = structure "authentication factor" {
    kind = field (type.enumeration (attrNames factor_kinds)) { };
    kinds = field factor_kind_settings { default = { }; };
    services = list_field type.text;
    position = field type.integer { default = 0; };
  };
  factor = specification plain_factor_structure {
    errors = kind_errors "authentication factor";
  };
  plain_participant_structure = structure "authentication participant" {
    kind = field (type.enumeration (attrNames participant_kinds)) { };
    kinds = field participant_kind_settings { default = { }; };
    phase = field (type.option (
      type.enumeration [
        "authentication"
        "credential_change"
        "session"
      ]
    )) { default = null; };
    services = list_field type.text;
  };
  participant_errors =
    arguments:
    kind_errors "authentication participant" arguments ++ phase_errors arguments;
  participant = specification plain_participant_structure {
    errors = participant_errors;
  };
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
        service
        factor
        participant
        ;
      kinds = {
        factor = factor_kinds;
        participant = participant_kinds;
      };
      work = authentication_work;
    };
  };
}

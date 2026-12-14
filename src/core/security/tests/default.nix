{ core }:
let
  inherit (builtins) attrNames;
  inherit (core.module_system) filling type;
  inherit (core.security.structures) authentication;
  service = filling {
    type = authentication.service;
    value.name = "login";
  };
  error_variants =
    structure: value:
    let
      arguments = {
        type = structure;
        inherit value;
      };
      type_errors = type.errors arguments;
      errors =
        if type_errors == [ ] then type.specification_errors arguments else type_errors;
    in
    map (settings_error: settings_error.variant) errors;
  error_paths =
    structure: value:
    map (settings_error: settings_error.path) (
      type.specification_errors {
        type = structure;
        inherit value;
      }
    );
  keyring_participant = {
    kind = "keyring";
    phase = "session";
  };
  registration.kind = "session_registration";
in
[
  {
    name =
      "a service opens a login session, refuses an empty password "
      + "and omits the record of the login by default";
    outcome = {
      inherit (service)
        session
        machine_authority
        empty_password
        login_record
        ;
    };
    expectation = {
      session = "login";
      machine_authority = "authentication";
      empty_password = false;
      login_record = false;
    };
  }
  {
    name = "a service states no purpose by default";
    outcome = service.purpose;
    expectation = null;
  }
  {
    name = "a service of the elevation conforms";
    outcome = error_variants authentication.service {
      name = "sudo";
      purpose = "elevation";
    };
    expectation = [ ];
  }
  {
    name = "a service refuses a purpose the stack does not know";
    outcome = error_variants authentication.service {
      name = "sudo";
      purpose = "sudo";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a factor of a service suffices in place of its password by default";
    outcome = service.factor_combination;
    expectation = "alternative";
  }
  {
    name = "a service may require a factor beside its password";
    outcome = error_variants authentication.service {
      name = "sudo-conjunction";
      factor_combination = "conjunction";
    };
    expectation = [ ];
  }
  {
    name = "a service knows no third combination of its factors";
    outcome = error_variants authentication.service {
      name = "login";
      factor_combination = "threshold";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a service refuses a text as the record of its login";
    outcome = error_variants authentication.service {
      name = "login";
      login_record = "retention";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the stack receives services, factors and participants";
    outcome = attrNames authentication.work.fields;
    expectation = [
      "factors"
      "participants"
      "services"
    ];
  }
  {
    name = "a factor applies to every purpose by default";
    outcome =
      (filling {
        type = authentication.factor;
        value = { };
      }).purposes;
    expectation = [ ];
  }
  {
    name = "a factor names neither a tool nor a module of a stack";
    outcome = error_variants authentication.factor {
      kind = "u2f";
      module = "/pam_u2f.so";
    };
    expectation = [
      "field_excess"
      "field_excess"
    ];
  }
  {
    name = "a factor refuses a purpose the stack does not know";
    outcome = error_variants authentication.factor { purposes = [ "sudo" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a participant of the keyring with its phase conforms";
    outcome = error_variants authentication.participant keyring_participant;
    expectation = [ ];
  }
  {
    name = "a participant takes part in a phase the stack knows";
    outcome = error_variants authentication.participant (
      keyring_participant // { phase = "auth"; }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a participant of the keyring without its phase is an error at the phase";
    outcome = error_paths authentication.participant (
      removeAttrs keyring_participant [ "phase" ]
    );
    expectation = [ [ "phase" ] ];
  }
  {
    name = "a registration with the session states no phase and conforms";
    outcome = error_variants authentication.participant registration;
    expectation = [ ];
  }
  {
    name = "a registration with the session that states a phase is an error at it";
    outcome = error_paths authentication.participant (
      registration // { phase = "authentication"; }
    );
    expectation = [ [ "phase" ] ];
  }
  {
    name = "a participant of a kind the stack does not know is a mismatch";
    outcome = error_variants authentication.participant { kind = "fingerprint"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a participant names no module of a stack";
    outcome = error_variants authentication.participant (
      registration // { module = "/pam_elogind.so"; }
    );
    expectation = [ "field_excess" ];
  }
]

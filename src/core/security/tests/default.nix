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
  u2f_factor = {
    kind = "u2f";
    kinds.u2f.key_file = "/etc/u2f_keys";
  };
  keyring_participant = {
    kind = "keyring";
    kinds.keyring = { };
    phase = "session";
  };
  registration = {
    kind = "session_registration";
    kinds.session_registration = { };
  };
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
      empty_password = "refusal";
      login_record = "omission";
    };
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
    name = "a service refuses a participle as the record of its login";
    outcome = error_variants authentication.service {
      name = "login";
      login_record = "kept";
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
    name = "the kinds of a factor are u2f and yubico otp";
    outcome = attrNames authentication.kinds.factor;
    expectation = [
      "u2f"
      "yubico_otp"
    ];
  }
  {
    name =
      "the kinds of a participant are the keyring, the services, the registration"
      + " and the environment of the session";
    outcome = attrNames authentication.kinds.participant;
    expectation = [
      "keyring"
      "runtime_directory"
      "session_environment"
      "session_registration"
    ];
  }
  {
    name = "a factor of u2f with the settings of its kind conforms";
    outcome = error_variants authentication.factor u2f_factor;
    expectation = [ ];
  }
  {
    name = "a factor applies to every service at the position 0 by default";
    outcome =
      let
        filled = filling {
          type = authentication.factor;
          value = u2f_factor;
        };
      in
      {
        inherit (filled) services position;
      };
    expectation = {
      services = [ ];
      position = 0;
    };
  }
  {
    name = "a factor names no module of a stack";
    outcome = error_variants authentication.factor (
      u2f_factor // { module = "/pam_u2f.so"; }
    );
    expectation = [ "field_excess" ];
  }
  {
    name = "a factor of a kind the stack does not know is a mismatch";
    outcome = error_variants authentication.factor {
      kind = "fingerprint";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a factor without the settings of its kind is an error at those settings";
    outcome = error_paths authentication.factor { kind = "u2f"; };
    expectation = [
      [
        "kinds"
        "u2f"
      ]
    ];
  }
  {
    name = "a factor with the settings of another kind is an error at those settings";
    outcome = error_paths authentication.factor (
      u2f_factor
      // {
        kinds = u2f_factor.kinds // {
          yubico_otp = { };
        };
      }
    );
    expectation = [
      [
        "kinds"
        "yubico_otp"
      ]
      [
        "kinds"
        "yubico_otp"
        "client"
      ]
    ];
  }
  {
    name = "a factor of u2f without its key file misses a field";
    outcome = error_variants authentication.factor {
      kind = "u2f";
      kinds.u2f = { };
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a factor of yubico otp works as a client by default";
    outcome =
      (filling {
        type = authentication.kinds.factor.yubico_otp;
        value = { };
      }).mode;
    expectation = "client";
  }
  {
    name = "a factor of u2f shows no cue and passes nothing beyond its key file by default";
    outcome = removeAttrs (filling {
      type = authentication.kinds.factor.u2f;
      value.key_file = "/etc/u2f_keys";
    }) [ "key_file" ];
    expectation = {
      cue = "omission";
      verification = {
        pin = null;
        user = null;
      };
      origin = null;
      unregistered_account = "refusal";
    };
  }
  {
    name = "a factor of u2f refuses a cue beside omission and display";
    outcome = error_variants authentication.factor (
      u2f_factor
      // {
        kinds.u2f = u2f_factor.kinds.u2f // {
          cue = "sound";
        };
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a factor of yubico otp as a client without its client is an error at it";
    outcome = error_paths authentication.factor {
      kind = "yubico_otp";
      kinds.yubico_otp = { };
    };
    expectation = [
      [
        "kinds"
        "yubico_otp"
        "client"
      ]
    ];
  }
  {
    name = "a factor of yubico otp as a client with its client conforms";
    outcome = error_variants authentication.factor {
      kind = "yubico_otp";
      kinds.yubico_otp.client = {
        identifier = "16";
        key_file = "/etc/yubikey_mappings";
      };
    };
    expectation = [ ];
  }
  {
    name = "a challenge response of yubico otp that names a client is an error at it";
    outcome = error_variants authentication.factor {
      kind = "yubico_otp";
      kinds.yubico_otp = {
        mode = "challenge_response";
        client = {
          identifier = "16";
          key_file = "/etc/yubikey_mappings";
        };
      };
    };
    expectation = [ "variant_field_excess" ];
  }
  {
    name = "a factor of yubico otp refuses a mode beside its two modes";
    outcome = error_variants authentication.factor {
      kind = "yubico_otp";
      kinds.yubico_otp.mode = "otp";
    };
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
    name = "a participant of the runtime directory states no settings";
    outcome = error_variants authentication.participant {
      kind = "runtime_directory";
      kinds.runtime_directory = { };
    };
    expectation = [ ];
  }
  {
    name = "a participant names no module of a stack";
    outcome = error_variants authentication.participant (
      registration // { module = "/pam_elogind.so"; }
    );
    expectation = [ "field_excess" ];
  }
]

{ core, platform }:
let
  inherit (core.module_system) type;
  inherit (platform.structures.security.authentication) work;
  work_errors =
    value:
    type.errors {
      type = work;
      inherit value;
    }
    ++ type.specification_errors {
      type = work;
      inherit value;
      path = [ ];
    };
  variants = value: map (stated_error: stated_error.variant) (work_errors value);
  paths = value: map (stated_error: stated_error.path) (work_errors value);
  factor = {
    kind = "u2f";
    kinds.u2f.key_file = "/etc/u2f_keys";
    module = "/pam_u2f/lib/security/pam_u2f.so";
  };
  keyring = {
    kind = "keyring";
    kinds.keyring = { };
    phase = "session";
    module = "/gnome-keyring/lib/security/pam_gnome_keyring.so";
  };
  environment = {
    kind = "session_environment";
    kinds.session_environment.file = "/etc/bus_environment";
  };
in
[
  {
    name = "a factor with its module and a participant with its module conform";
    outcome = variants {
      factors = [ factor ];
      participants = [
        keyring
        environment
      ];
    };
    expectation = [ ];
  }
  {
    name = "a factor without its module is an error";
    outcome = variants { factors = [ (removeAttrs factor [ "module" ]) ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a participant of a kind with a module that names none is an error at its module";
    outcome = paths { participants = [ (removeAttrs keyring [ "module" ]) ]; };
    expectation = [
      [
        "participants"
        0
        "module"
      ]
    ];
  }
  {
    name = "a participant of the session environment names no module of its own";
    outcome = variants {
      participants = [ (environment // { module = "/pam_env.so"; }) ];
    };
    expectation = [ "variant_field_excess" ];
  }
  {
    name = "a participant keeps the rules of its kind of the core";
    outcome = variants {
      participants = [ (removeAttrs keyring [ "phase" ]) ];
    };
    expectation = [ "variant_field_absence" ];
  }
]

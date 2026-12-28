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
  factor.modules.pam = {
    path = "/pam_u2f/lib/security/pam_u2f.so";
    arguments = [ "authfile=/etc/u2f_keys" ];
  };
  keyring = {
    kind = "keyring";
    phase = "session";
    modules.pam = {
      path = "/gnome-keyring/lib/security/pam_gnome_keyring.so";
      arguments = [ "auto_start" ];
    };
  };
in
[
  {
    name = "a factor and a participant with their modules conform";
    outcome = variants {
      factors = [ factor ];
      participants = [ keyring ];
    };
    expectation = [ ];
  }
  {
    name = "a factor without its modules is an error";
    outcome = variants { factors = [ { } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a module states its path";
    outcome = variants { factors = [ { modules.pam.arguments = [ ]; } ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a participant retains the rules of its kind of the core";
    outcome = variants {
      participants = [ (removeAttrs keyring [ "phase" ]) ];
    };
    expectation = [ "variant_field_absence" ];
  }
]

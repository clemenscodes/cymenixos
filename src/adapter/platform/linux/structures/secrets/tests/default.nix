{ core, platform }:
let
  inherit (core.module_system) filling type;
  inherit (platform.structures.secrets) secret identities;
  error_variant = secret_error: secret_error.variant;
  variants =
    structure_type: value:
    let
      stated_errors = type.errors {
        type = structure_type;
        inherit value;
      };
    in
    map error_variant stated_errors;
in
[
  {
    name = "a secret belongs to the machine and only its owner reads it by default";
    outcome = filling {
      type = secret;
      value.name = "wifi";
    };
    expectation = {
      name = "wifi";
      owner = null;
      mode = "0400";
    };
  }
  {
    name = "a secret without a name is a field absence";
    outcome = variants secret { owner = "alice"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "the identities name no identity of the remote shell by default";
    outcome = filling {
      type = identities;
      value.decryption = "/var/keys/age.txt";
    };
    expectation = {
      decryption = "/var/keys/age.txt";
      remote_shell = null;
    };
  }
  {
    name = "the identities without the identity of the decryption miss a field";
    outcome = variants identities { remote_shell = "/etc/ssh/host_key"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "the identities are named by what they serve, never by a tool";
    outcome = variants identities {
      decryption = "/var/keys/age.txt";
      ssh = "/etc/ssh/host_key";
    };
    expectation = [ "field_excess" ];
  }
]

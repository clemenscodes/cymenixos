{ core, platform }:
let
  inherit (core.module_system) filling type;
  inherit (platform.structures.secrets) offer;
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
    name = "an offered secret belongs to the machine and only its owner reads it by default";
    outcome = filling {
      type = offer;
      value = {
        name = "wifi";
        source = "/store/wifi";
      };
    };
    expectation = {
      name = "wifi";
      source = "/store/wifi";
      owner = null;
      mode = "0400";
      provision_path = null;
    };
  }
  {
    name = "an offered secret without a name and a source misses both fields";
    outcome = variants offer { owner = "alice"; };
    expectation = [
      "field_absence"
      "field_absence"
    ];
  }
]

{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  partitions = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = partitions.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a partition is plaintext unless it states its encryption";
    outcome = partitions.settings.fields.encryption.default;
    expectation = "plaintext";
  }
  {
    name = "a ciphertext partition conforms to the settings of a partition";
    outcome = errors {
      position = 1;
      encryption = "ciphertext";
    };
    expectation = [ ];
  }
  {
    name = "an encryption beside plaintext and ciphertext is a type mismatch";
    outcome = errors {
      position = 1;
      encryption = "luks";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a partition contains data unless it states its purpose";
    outcome = partitions.settings.fields.purpose.default;
    expectation = "data";
  }
  {
    name = "a partition for the core image of a bootloader conforms";
    outcome = errors {
      position = 1;
      purpose = "boot_code";
    };
    expectation = [ ];
  }
  {
    name = "a purpose beside data and boot_code is a type mismatch";
    outcome = errors {
      position = 1;
      purpose = "swap";
    };
    expectation = [ "type_mismatch" ];
  }
]

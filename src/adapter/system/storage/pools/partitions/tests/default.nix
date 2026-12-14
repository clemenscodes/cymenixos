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
    name = "a partition states no role, since the bootloader names the partitions it needs";
    outcome = errors {
      position = 1;
      role = "efi_system";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a partition is plaintext unless it states its encryption";
    outcome = partitions.settings.fields.encryption.default;
    expectation = false;
  }
  {
    name = "a ciphertext partition conforms to the settings of a partition";
    outcome = errors {
      position = 1;
      encryption = true;
    };
    expectation = [ ];
  }
  {
    name = "an encryption that is no boolean is a type mismatch";
    outcome = errors {
      position = 1;
      encryption = "luks";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a partition takes the rest of its disk unless it states its size";
    outcome = partitions.settings.fields.size.default;
    expectation = "100%";
  }
  {
    name = "a partition belongs to the system unless it states a preservation";
    outcome = partitions.settings.fields.preservation.default;
    expectation = null;
  }
  {
    name = "a foreign partition conforms with its identifier";
    outcome = errors {
      position = 1;
      preservation.identifier = "6f1e2a7c-3b4d-4e5f-8a9b-0c1d2e3f4a5b";
    };
    expectation = [ ];
  }
  {
    name = "a preservation without the identifier of the foreign partition misses a field";
    outcome = errors {
      position = 1;
      preservation = { };
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a purpose is no setting of a partition";
    outcome = errors {
      position = 1;
      purpose = "boot_code";
    };
    expectation = [ "field_excess" ];
  }
]

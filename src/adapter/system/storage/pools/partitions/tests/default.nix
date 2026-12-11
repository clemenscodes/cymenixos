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
    name = "a foreign partition conforms with its identifier and the type of its table";
    outcome = errors {
      position = 1;
      type = "c12a7328-f81f-11d2-ba4b-00a0c93ec93b";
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
    name = "a purpose is no setting of a partition, since its type states what it is";
    outcome = errors {
      position = 1;
      purpose = "boot_code";
    };
    expectation = [ "field_excess" ];
  }
]

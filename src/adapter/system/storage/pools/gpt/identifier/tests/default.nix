_:
let
  inherit (builtins) concatStringsSep match;
  identifier = import ../.;
  entries = {
    pool = "system";
    partition = "vault";
  };
  vault_identifier = identifier entries;
  data_identifier = identifier (entries // { pool = "data"; });
  guid_pattern = concatStringsSep "-" [
    "[0-9a-f]{8}"
    "[0-9a-f]{4}"
    "4[0-9a-f]{3}"
    "8[0-9a-f]{3}"
    "[0-9a-f]{12}"
  ];
in
[
  {
    name = "the identifier of a partition follows from its pool and its name";
    outcome =
      vault_identifier == identifier entries && vault_identifier != data_identifier;
    expectation = true;
  }
  {
    name = "the identifier of a partition has the form of a GUID";
    outcome = match guid_pattern vault_identifier != null;
    expectation = true;
  }
]

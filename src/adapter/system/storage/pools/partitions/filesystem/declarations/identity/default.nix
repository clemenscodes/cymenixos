{ cymenixos }:
let
  inherit (builtins) match;
  inherit (cymenixos) error;
  inherit (cymenixos.packages.lib) optional;
  patterns = {
    uuid = "[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}";
    volume_identifier = "[0-9A-F]{4}-[0-9A-F]{4}";
  };
  expectations = {
    uuid = "a UUID in lowercase, such as 3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
    volume_identifier = "a volume identifier of vfat in uppercase, such as 1A2B-3C4D";
  };
  conformity = name: value: match patterns.${name} value != null;
in
{
  errors =
    {
      adapter_name,
      name,
      value,
    }:
    optional (value != null && !(conformity name value)) (
      error.mismatch.type {
        path = [
          "adapters"
          adapter_name
          name
        ];
        expectation = expectations.${name};
        finding = value;
      }
    );
  boot_identity =
    value:
    if value == null then
      null
    else
      {
        kind = "uuid";
        inherit value;
      };
}

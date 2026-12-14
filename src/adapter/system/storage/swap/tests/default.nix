{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos) type;
  swap = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = swap.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a swap omits the resumption unless it states one";
    outcome = swap.settings.fields.resumption.default;
    expectation = false;
  }
  {
    name = "a swap file with its path and size and a resumption conforms";
    outcome = errors {
      file = {
        path = "/swap/swapfile";
        size = "16G";
      };
      resumption = true;
    };
    expectation = [ ];
  }
  {
    name = "a swap without its file misses a field";
    outcome = errors { resumption = true; };
    expectation = [ "field_absence" ];
  }
  {
    name = "an offset of the resumption is no setting of a swap";
    outcome = errors {
      file.path = "/swap/swapfile";
      resumption = {
        offset = 533760;
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a swap reads the file systems of the partitions and of the volumes";
    outcome = attrNames swap.dependencies;
    expectation = [
      "partition_file_systems"
      "volume_file_systems"
    ];
  }
]

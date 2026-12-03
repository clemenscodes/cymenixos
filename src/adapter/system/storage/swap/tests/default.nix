{ cymenixos, ... }:
let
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
    expectation = "omission";
  }
  {
    name = "a swap file with its path and size and a resumption conforms";
    outcome = errors {
      file = {
        path = "/swap/swapfile";
        size = "16G";
      };
      resumption = "attempt";
    };
    expectation = [ ];
  }
  {
    name = "a swap without its file misses a field";
    outcome = errors { resumption = "attempt"; };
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
]

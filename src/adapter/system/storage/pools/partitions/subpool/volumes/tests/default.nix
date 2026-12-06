{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  volumes = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = volumes.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a volume is an entry of any number, and a change installs";
    outcome = {
      inherit (volumes) entry;
      cardinality = volumes.adapters.name;
      cost = volumes.adapter_cost.name;
    };
    expectation = {
      entry = "volume";
      cardinality = "multiple";
      cost = "installation";
    };
  }
  {
    name = "a volume has no size and no growth unless it states them";
    outcome = filling {
      type = volumes.settings;
      value = { };
    };
    expectation = {
      size = null;
      growth = null;
    };
  }
  {
    name = "a volume with a size conforms";
    outcome = errors { size = "50G"; };
    expectation = [ ];
  }
  {
    name = "a size that is a number is a type mismatch";
    outcome = errors { size = 50; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a name is no setting of a volume";
    outcome = errors { name = "root"; };
    expectation = [ "field_excess" ];
  }
]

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
    name = "a volume is an entry, a subpool must state one, and a change installs";
    outcome = {
      inherit (volumes) entry;
      presence = volumes.presence.name;
      cost = volumes.adapter_cost.name;
    };
    expectation = {
      entry = "volume";
      presence = "requirement";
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

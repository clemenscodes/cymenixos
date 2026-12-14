{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  time_zone = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = time_zone.settings;
        inherit value;
      }
    );
in
[
  {
    name = "the time zone is an option of the flavor";
    outcome = time_zone.adapters.name;
    expectation = "optional";
  }
  {
    name = "replacing the time zone costs an activation";
    outcome = time_zone.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a zone name that is text conforms";
    outcome = errors { name = "Europe/Berlin"; };
    expectation = [ ];
  }
  {
    name = "a time zone without its zone name misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a zone name that is a number is no text";
    outcome = errors { name = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting the time zone does not declare is refused";
    outcome = errors {
      name = "Europe/Berlin";
      offset = 1;
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of the time zone offers its name";
    outcome = type.errors {
      type = time_zone.interface;
      value.name = "Europe/Berlin";
    };
    expectation = [ ];
  }
]

{ cymenixos, ... }:
let
  inherit (cymenixos) type;
  host_name = import ../. { inherit cymenixos; };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = host_name.settings;
        inherit value;
      }
    );
in
[
  {
    name = "every flavor requires a host name";
    outcome = host_name.presence.name;
    expectation = "requirement";
  }
  {
    name = "replacing the host name costs an activation";
    outcome = host_name.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "a host name that is text conforms";
    outcome = errors { name = "cymenixos"; };
    expectation = [ ];
  }
  {
    name = "a host name that is missing is a missing field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "a host name that is a number is no text";
    outcome = errors { name = 7; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a setting the host name does not declare is refused";
    outcome = errors {
      name = "cymenixos";
      domain = "example";
    };
    expectation = [ "field_excess" ];
  }
]

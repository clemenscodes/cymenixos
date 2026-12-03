{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  resolution = import ../. { inherit cymenixos; };
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = resolution.settings;
        inherit value;
      }
    );
  filled = filling {
    type = resolution.settings;
    value = { };
  };
in
[
  {
    name = "a resolution states no nameserver by default";
    outcome = filled.nameservers;
    expectation = [ ];
  }
  {
    name = "a resolution with nameservers as texts conforms";
    outcome = errors {
      nameservers = [
        "1.1.1.1"
        "9.9.9.9"
      ];
    };
    expectation = [ ];
  }
  {
    name = "a nameserver that is a number is no text";
    outcome = errors { nameservers = [ 1 ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a resolution is no setting that the port does not declare";
    outcome = errors { search_domain = "local"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of a resolution names the program of its records";
    outcome = resolution.interface.fields ? record_program;
    expectation = true;
  }
  {
    name = "the cost of a resolution is its activation";
    outcome = resolution.adapter_cost.name;
    expectation = "activation";
  }
]

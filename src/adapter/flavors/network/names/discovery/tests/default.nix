{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  discovery = import ../. { inherit cymenixos; };
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = discovery.settings;
        inherit value;
      }
    );
  filled = filling {
    type = discovery.settings;
    value = { };
  };
in
[
  {
    name = "a discovery publishes nothing by default";
    outcome = filled.publications;
    expectation = [ ];
  }
  {
    name = "a discovery publishes addresses and account services";
    outcome = errors {
      publications = [
        "addresses"
        "account_services"
      ];
    };
    expectation = [ ];
  }
  {
    name = "a publication that the port does not name is refused";
    outcome = errors { publications = [ "workstation" ]; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a discovery is no setting that the port does not declare";
    outcome = errors { domain = "local"; };
    expectation = [ "field_excess" ];
  }
]

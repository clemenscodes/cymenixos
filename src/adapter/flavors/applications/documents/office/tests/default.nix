{ cymenixos }:
let
  inherit (cymenixos)
    cost
    filling
    presence
    type
    ;
  office = import ../. { inherit cymenixos; };
  filled_interface = filling {
    type = office.interface;
    value.application.command = "tool";
  };
  variant = stated_error: stated_error.variant;
  interface_errors =
    value:
    let
      stated_errors = type.errors {
        type = office.interface;
        inherit value;
      };
    in
    map variant stated_errors;
  marker_name = marker: marker.name;
in
[
  {
    name = "the office of documents is a role of an account";
    outcome = map marker_name office.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "an adapter of the office of documents costs an activation";
    outcome = office.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave out the office of documents";
    outcome = office.presence;
    expectation = presence.option;
  }
  {
    name = "the office of documents has no entry and no setting";
    outcome = {
      inherit (office) entry;
      settings = office.settings.fields;
    };
    expectation = {
      entry = null;
      settings = { };
    };
  }
  {
    name = "the office of documents states its command and nothing else by default";
    outcome = filled_interface;
    expectation.application = {
      command = "tool";
      desktop_entry = null;
      media_types = [ ];
    };
  }
  {
    name = "the office of documents without its command misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
]

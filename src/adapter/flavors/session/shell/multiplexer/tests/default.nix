{ cymenixos, ... }:
let
  inherit (builtins) removeAttrs;
  inherit (cymenixos)
    cost
    filling
    presence
    type
    ;
  port = import ../. { inherit cymenixos; };
  type_errors =
    structure_type: value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = structure_type;
        inherit value;
      }
    );
  setting_errors = type_errors port.settings;
  reception_errors = type_errors port.reception.structure;
  account_label = {
    name = "claude-account-label";
    agent = "claude";
    program = "/bin/claude-account";
  };
in
[
  {
    name = "a multiplexer of the shell belongs to a user";
    outcome = port.markers;
    expectation = [ cymenixos.authority.account_marker ];
  }
  {
    name = "replacing a multiplexer of the shell costs an activation";
    outcome = port.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave the multiplexers of the shell out";
    outcome = port.presence;
    expectation = presence.option;
  }
  {
    name = "a flavor selects its multiplexers side by side as a list of adapters";
    outcome = {
      cardinality = port.adapters.name;
      inherit (port) entry;
    };
    expectation = {
      cardinality = "list";
      entry = null;
    };
  }
  {
    name = "a multiplexer of the shell has no settings of its own";
    outcome = setting_errors { package = "starship"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a multiplexer receives no label by default";
    outcome = filling {
      type = port.reception.structure;
      value = { };
    };
    expectation.labels = [ ];
  }
  {
    name = "a label states its name, its agent and its program alone";
    outcome = filling {
      type = port.reception.structure;
      value.labels = [ account_label ];
    };
    expectation.labels = [ account_label ];
  }
  {
    name = "a label without the program that yields its text misses a field";
    outcome = reception_errors {
      labels = [ (removeAttrs account_label [ "program" ]) ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a label states no place of the pane";
    outcome = reception_errors {
      labels = [ (account_label // { place = "window_title"; }) ];
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a multiplexer offers nothing";
    outcome = port.interface.fields;
    expectation = { };
  }
]

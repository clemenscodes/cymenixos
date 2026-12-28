{ cymenixos, ... }:
let
  inherit (builtins) attrNames removeAttrs;
  inherit (cymenixos)
    cost
    filling
    type
    ;
  inherit (cymenixos.ports.flavors.appearance) theme;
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
  inherit (cymenixos.ports.flavors.applications.development) assistants;
  label_errors = labels: type_errors assistants.interface { inherit labels; };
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
    outcome = port.adapters.name;
    expectation = "list";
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
    name = "a setting the multiplexers do not declare is refused";
    outcome = setting_errors { package = "starship"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a terminal attaches no multiplexer by default";
    outcome =
      (filling {
        type = port.settings;
        value = { };
      }).automatic_attachment;
    expectation = false;
  }
  {
    name = "an attachment the multiplexers do not know is refused";
    outcome = setting_errors { automatic_attachment = "always"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "an assistant offers the multiplexer no label by default";
    outcome =
      (filling {
        type = assistants.interface;
        value = { };
      }).labels;
    expectation = [ ];
  }
  {
    name = "a label states its name, its agent and its program alone";
    outcome = label_errors [ account_label ];
    expectation = [ ];
  }
  {
    name = "a label without the program that yields its text misses a field";
    outcome = label_errors [ (removeAttrs account_label [ "program" ]) ];
    expectation = [ "field_absence" ];
  }
  {
    name = "a label states no location of the pane";
    outcome = label_errors [ (account_label // { location = "window_title"; }) ];
    expectation = [ "field_excess" ];
  }
  {
    name =
      "a multiplexer reads the theme of its user where the flavor has one, and the labels"
      + " of every assistant";
    outcome = {
      theme = port.dependencies.theme == type.option (type.adapter theme);
      assistants =
        port.dependencies.assistants == type.map (
          type.adapter cymenixos.ports.flavors.applications.development.assistants
        );
    };
    expectation = {
      theme = true;
      assistants = true;
    };
  }
  {
    name = "a multiplexer states no exception of the theme by default";
    outcome =
      (filling {
        type = port.settings;
        value = { };
      }).appearance.theme.palette.accent;
    expectation = null;
  }
  {
    name = "a multiplexer offers the aliases of the shell alone";
    outcome = attrNames port.interface.fields;
    expectation = [ "aliases" ];
  }
]

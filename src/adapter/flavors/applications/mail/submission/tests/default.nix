{ cymenixos }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.ports.flavors.applications.mail) accounts submission;
  variants = errors: map (stated_error: stated_error.variant) errors;
  filled_settings = filling {
    type = submission.settings;
    value = { };
  };
  interface_errors =
    value:
    variants (
      type.errors {
        type = submission.interface;
        inherit value;
      }
    );
  setting_errors =
    value:
    variants (
      type.errors {
        type = submission.settings;
        inherit value;
      }
    );
  interface.program = "/usr/bin/msmtp";
in
[
  {
    name = "the submission of mail is a role of a user";
    outcome = map (marker: marker.name) submission.markers;
    expectation = [ "authority.account" ];
  }
  {
    name = "a flavor may leave out the submission of mail";
    outcome = submission.adapters.name;
    expectation = "list";
  }
  {
    name = "an adapter of the submission of mail costs an activation";
    outcome = submission.adapter_cost.name;
    expectation = "activation";
  }
  {
    name = "every submitter of mail is one of a list of adapters";
    outcome = submission.adapters.name;
    expectation = "list";
  }
  {
    name = "the submitters of mail name no default submitter by default";
    outcome = filled_settings.default_submitter;
    expectation = null;
  }
  {
    name = "the default submitter of mail names an adapter the node selects";
    outcome = setting_errors { default_submitter = "msmtp"; };
    expectation = [ ];
  }
  {
    name = "the submission of mail reads the collection of the accounts";
    outcome = submission.dependencies.accounts == type.collection accounts;
    expectation = true;
  }
  {
    name = "the interface offers the program that submits";
    outcome = interface_errors interface;
    expectation = [ ];
  }
  {
    name = "an interface without the program that submits misses a field";
    outcome = interface_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "the interface states no default submitter by default";
    outcome =
      (filling {
        type = submission.interface;
        value = interface;
      }).default_selection;
    expectation = false;
  }
]

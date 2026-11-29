{core}: let
  inherit (core) permission;
  audio = permission.resource {
    name = "audio";
    kind = permission.resource_kind {
      name = "audio";
      actions = ["use"];
    };
  };
  desktop = permission.role "desktop" [(permission.grant audio ["use"] {condition = permission.condition.presence;})];
  authorization = {
    accounts.alice = {
      roles = [desktop];
      grants = [(permission.grant audio ["record"] {})];
    };
  };
in [
  {
    name = "an action the resource kind lacks is an action absence";
    outcome = permission.errors {inherit authorization;};
    expectation = [
      {
        variant = "action_absence";
        path = ["accounts" "alice" "grants" 0 "actions" 0];
        kind_name = "audio";
        action_name = "record";
      }
    ];
  }
  {
    name = "the effective grants of an account name the role of every grant";
    outcome = permission.effective_grants {
      inherit authorization;
      account_name = "alice";
    };
    expectation = [
      {
        resource_name = "audio";
        actions = ["record"];
        role_name = null;
      }
      {
        resource_name = "audio";
        actions = ["use"];
        role_name = "desktop";
      }
    ];
  }
  {
    name = "a negation is a condition of a single condition";
    outcome = permission.condition.negation permission.condition.origin_network;
    expectation = {
      variant = "negation";
      conditions = [{variant = "origin_network";}];
    };
  }
]

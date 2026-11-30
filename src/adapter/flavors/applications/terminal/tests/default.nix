{ core, platform }:
let
  inherit (core.module_system) cost presence;
  terminal = platform.tree.ports.flavors.applications.terminal;
in
[
  {
    name = "the terminal is a role, which belongs to an account";
    outcome = terminal.markers;
    expectation = [ core.authority.account_marker ];
  }
  {
    name = "an adapter of the terminal costs an activation";
    outcome = terminal.adapter_cost;
    expectation = cost.activation;
  }
  {
    name = "a flavor may leave out the terminal, which has no entry";
    outcome = {
      inherit (terminal) presence entry;
    };
    expectation = {
      presence = presence.option;
      entry = null;
    };
  }
  {
    name = "the terminal states no exception of the appearance by default";
    outcome =
      (core.module_system.filling {
        type = terminal.settings;
        value = { };
      }).appearance == core.module_system.filling {
        type = core.appearance.structures.exception;
        value = { };
      };
    expectation = true;
  }
  {
    name = "the interface of the terminal is an application";
    outcome = terminal.interface;
    expectation = platform.structures.applications.application;
  }
]

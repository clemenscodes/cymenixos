{ cymenixos }:
let
  inherit (cymenixos) cost presence;
  inherit (cymenixos.tree.ports.flavors.applications) terminal;
in
[
  {
    name = "the terminal is a role, which belongs to an account";
    outcome = terminal.markers;
    expectation = [ cymenixos.authority.account_marker ];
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
      (cymenixos.filling {
        type = terminal.settings;
        value = { };
      }).appearance == cymenixos.filling {
        type = cymenixos.appearance.structures.exception;
        value = { };
      };
    expectation = true;
  }
  {
    name = "the interface of the terminal is an application";
    outcome = terminal.interface;
    expectation = cymenixos.linux.structures.applications.interface;
  }
]

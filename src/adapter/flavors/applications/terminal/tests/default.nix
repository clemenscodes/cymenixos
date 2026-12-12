{ cymenixos }:
let
  inherit (cymenixos) cost filling presence;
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
    name = "a flavor may leave out the terminals, a list of adapters";
    outcome = {
      inherit (terminal) presence;
      adapters = terminal.adapters.name;
    };
    expectation = {
      presence = presence.option;
      adapters = "list";
    };
  }
  {
    name = "the terminals name no default terminal by default";
    outcome =
      (filling {
        type = terminal.settings;
        value = { };
      }).default_terminal;
    expectation = null;
  }
  {
    name = "the terminal states no exception of the appearance by default";
    outcome =
      (filling {
        type = terminal.settings;
        value = { };
      }).appearance == filling {
        type = cymenixos.appearance.structures.exception;
        value = { };
      };
    expectation = true;
  }
  {
    name = "the interface of the terminal is an application";
    outcome = terminal.interface;
    expectation = cymenixos.linux.structures.applications.tool_interface;
  }
  {
    name = "the terminals keep the bell, the confirmation and the scrollback of the program";
    outcome =
      let
        settings = filling {
          type = terminal.settings;
          value = { };
        };
      in
      {
        inherit (settings) bell confirmation scrollback;
      };
    expectation = {
      bell.audio = null;
      confirmation.closing = null;
      scrollback.lines = null;
    };
  }
]

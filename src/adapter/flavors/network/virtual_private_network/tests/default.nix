{ cymenixos, ... }:
let
  inherit (cymenixos) filling type;
  inherit (cymenixos.tree.nodes."flavors/network/virtual_private_network")
    port
    ;
  variant = stated_error: stated_error.variant;
  errors =
    value:
    map variant (
      type.errors {
        type = port.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a virtual private network names the file of its account";
    outcome =
      (filling {
        type = port.settings;
        value.account_file = "/run/secrets/account";
      }).account_file;
    expectation = "/run/secrets/account";
  }
  {
    name = "a virtual private network without its account file misses a field";
    outcome = errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "an account file that is a number is no text";
    outcome = errors { account_file = 1; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a virtual private network names the account, never its number";
    outcome = errors {
      account_file = "/run/secrets/account";
      account = "1234";
    };
    expectation = [ "field_excess" ];
  }
  {
    name = "a virtual private network isolates the local network by default";
    outcome =
      (filling {
        type = port.settings;
        value.account_file = "/run/secrets/account";
      }).local_network;
    expectation = "isolation";
  }
  {
    name = "a virtual private network that keeps the local network reachable conforms";
    outcome = errors {
      account_file = "/run/secrets/account";
      local_network = "access";
    };
    expectation = [ ];
  }
  {
    name = "an access to the local network that the port does not name is refused";
    outcome = errors {
      account_file = "/run/secrets/account";
      local_network = "partial";
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a virtual private network may go without a resolution of names";
    outcome = port.dependencies.name_resolution.variant;
    expectation = "option";
  }
  {
    name = "a virtual private network starts its connection by hand by default";
    outcome =
      (filling {
        type = port.settings;
        value.account_file = "/run/secrets/account";
      }).connection.start;
    expectation = "manual";
  }
  {
    name = "a start of the connection that the port does not name is refused";
    outcome = map errors [
      {
        account_file = "/run/secrets/account";
        connection.start = "automatic";
      }
      {
        account_file = "/run/secrets/account";
        connection.start = "eager";
      }
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
]

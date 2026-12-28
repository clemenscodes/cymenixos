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
  filled_settings = filling {
    type = port.settings;
    value = { };
  };
in
[
  {
    name = "an empty virtual private network conforms";
    outcome = errors { };
    expectation = [ ];
  }
  {
    name = "the file of the account belongs to the adapter of the provider, never the port";
    outcome = errors { account_file = "/run/secrets/account"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "a virtual private network isolates the local network by default";
    outcome = filled_settings.local_network;
    expectation.access = false;
  }
  {
    name = "a virtual private network that retains the local network reachable conforms";
    outcome = errors { local_network.access = true; };
    expectation = [ ];
  }
  {
    name = "an access to the local network is a boolean, never a text";
    outcome = errors { local_network.access = "partial"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a virtual private network may go without a resolution of names";
    outcome = port.dependencies.name_resolution.variant;
    expectation = "option";
  }
  {
    name = "a virtual private network starts its connection by hand by default";
    outcome = filled_settings.connection.automation;
    expectation = false;
  }
  {
    name = "the automation of the connection is a boolean, never a text";
    outcome = map errors [
      { connection.automation = true; }
      { connection.automation = "eager"; }
    ];
    expectation = [
      [ ]
      [ "type_mismatch" ]
    ];
  }
]

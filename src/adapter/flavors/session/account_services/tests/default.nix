{ cymenixos, ... }:
let
  inherit (cymenixos)
    process
    type
    ;
  account_services = import ../. { inherit cymenixos; };
  runit = import ../runit { inherit cymenixos; };
  marker_name = marker: marker.name;
  errors =
    stated_type: value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = stated_type;
        inherit value;
      }
    );
  service = {
    name = "agent";
    invocation = process.invocation "/usr/bin/agent" [ ];
  };
in
[
  {
    name = "the services of the accounts are an option";
    outcome = account_services.adapters.name;
    expectation = "optional";
  }
  {
    name = "a change of the services of the accounts needs a reboot";
    outcome = account_services.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name = "the services of the accounts belong to the machine";
    outcome = map marker_name account_services.markers;
    expectation = [ "authority.machine" ];
  }
  {
    name =
      "the services of the accounts of runit read the home of every user from the"
      + " channel home";
    outcome = {
      inherit (runit.dependencies.realizations.home) variant channel;
    };
    expectation = {
      variant = "realizations";
      channel = "home";
    };
  }
  {
    name = "a setting of the port of the services of the accounts is unknown";
    outcome = errors account_services.settings { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the services of the accounts need no work to receive";
    outcome = errors cymenixos.linux.structures.channels.account_services { };
    expectation = [ ];
  }
  {
    name = "the services of accounts receive a login and a graphical session";
    outcome = errors cymenixos.linux.structures.channels.account_services {
      services = {
        login = [ service ];
        graphical_session = [ service ];
      };
    };
    expectation = [ ];
  }
  {
    name = "a service of an account without its invocation misses a field";
    outcome = errors cymenixos.linux.structures.channels.account_services {
      services.login = [ { name = "agent"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a service of the graphical session that is no map is a mismatch";
    outcome = errors cymenixos.linux.structures.channels.account_services {
      services.graphical_session = [ "agent" ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the account services depend on no login, whose runtime directories a system knows";
    outcome = account_services.dependencies ? login;
    expectation = false;
  }
]

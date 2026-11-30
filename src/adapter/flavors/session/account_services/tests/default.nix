{ core, platform }:
let
  inherit (core.module_system) type;
  inherit (core) process;
  account_services = import ../. {
    inherit core;
    inherit (platform.tree) ports;
  };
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
    outcome = account_services.presence.name;
    expectation = "option";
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
      "the services of the accounts read the home of every user through the"
      + " contributions to the preferences";
    outcome = {
      inherit (account_services.dependencies.preferences) variant;
      port = account_services.dependencies.preferences.port.key;
    };
    expectation = {
      variant = "reception";
      port = "preferences.(user)";
    };
  }
  {
    name = "a setting of the port of the services of the accounts is unknown";
    outcome = errors account_services.settings { extra = 1; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the services of the accounts need no work to receive";
    outcome = errors account_services.reception.structure { };
    expectation = [ ];
  }
  {
    name = "the services of accounts receive a login and a graphical session";
    outcome = errors account_services.reception.structure {
      services = {
        login = [ service ];
        graphical_session = [ service ];
      };
    };
    expectation = [ ];
  }
  {
    name = "a service of an account without its invocation misses a field";
    outcome = errors account_services.reception.structure {
      services.login = [ { name = "agent"; } ];
    };
    expectation = [ "field_absence" ];
  }
  {
    name = "a service of the graphical session that is no map is a mismatch";
    outcome = errors account_services.reception.structure {
      services.graphical_session = [ "agent" ];
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the account services depend on the login, which may be absent";
    outcome = account_services.dependencies ? login;
    expectation = true;
  }
]

{ core, platform }:
let
  inherit (builtins) attrNames;
  inherit (core.module_system) filling;
  login = import ../login { inherit core; };
  account_services = import ../account_services {
    inherit core;
    ports = { };
  };
  elogind = import ../login/elogind {
    inherit core platform;
    ports = { };
    packages = { };
  };
  elogind_settings = filling {
    type = elogind.settings;
    value = { };
  };
in
[
  {
    name = "a change of the adapter of the login needs a reboot";
    outcome = login.adapter_cost.name;
    expectation = "reboot";
  }
  {
    name =
      "the services of the accounts receive the services of the login "
      + "and of the graphical session";
    outcome = attrNames account_services.reception.structure.fields.services.type.fields;
    expectation = [
      "graphical_session"
      "login"
    ];
  }
  {
    name = "elogind suspends on the lid and powers off on the key by default";
    outcome = elogind_settings.actions;
    expectation = {
      lid_switch = {
        machine = "suspension";
        dock = "inaction";
      };
      power_key = "power_off";
    };
  }
]

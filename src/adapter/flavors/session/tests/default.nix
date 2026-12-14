{ cymenixos, ... }:
let
  inherit (builtins) attrNames;
  inherit (cymenixos)
    filling
    ;
  login = import ../login { inherit cymenixos; };
  stated_actions =
    (filling {
      type = login.settings;
      value.actions = { };
    }).actions;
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
    outcome =
      let
        inherit (cymenixos.linux.structures.channels) account_services;
      in
      attrNames account_services.fields.services.type.fields;
    expectation = [
      "graphical_session"
      "login"
    ];
  }
  {
    name = "stated actions of the login suspend on the lid and power off on the key by default";
    outcome = {
      inherit (stated_actions) lid_switch;
      inherit (stated_actions.keys) power;
    };
    expectation = {
      lid_switch = {
        machine = "suspension";
        dock = null;
      };
      power = "power_off";
    };
  }
]

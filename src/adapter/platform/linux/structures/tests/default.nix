{ core }:
let
  inherit (builtins) attrNames mapAttrs;
  structures = import ../. { inherit core; };
  structure_names = _: attrNames;
in
[
  {
    name = "the platform extends six concepts of the core";
    outcome = attrNames structures;
    expectation = [
      "applications"
      "generation"
      "login"
      "permission"
      "secrets"
      "services"
    ];
  }
  {
    name = "every concept yields the structures of Linux that extend it";
    outcome = mapAttrs structure_names structures;
    expectation = {
      applications = [
        "application"
        "interface"
        "tool_interface"
      ];
      generation = [
        "account_record"
        "activation_work"
        "configuration_file"
        "host_names"
        "managed_directory"
        "membership"
        "privileged_program"
        "service_account"
      ];
      login = [ "login" ];
      permission = [
        "realization"
        "work"
      ];
      secrets = [
        "identities"
        "secret"
      ];
      services = [
        "bus_access"
        "bus_work"
        "device_access"
        "device_kind"
        "device_work"
        "message"
      ];
    };
  }
]

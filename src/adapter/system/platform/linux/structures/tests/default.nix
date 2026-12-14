{ core }:
let
  inherit (builtins) attrNames mapAttrs removeAttrs;
  structures = import ../. { inherit core; };
  structure_names = _: attrNames;
in
[
  {
    name =
      "the platform extends seven concepts of the core, states its shells, its desktops,"
      + " its kernels, its boot files and its channels";
    outcome = attrNames structures;
    expectation = [
      "applications"
      "boot"
      "channels"
      "desktop"
      "generation"
      "kernel"
      "permission"
      "secrets"
      "security"
      "services"
      "shell"
      "storage"
    ];
  }
  {
    name = "every concept yields the structures of Linux that extend it";
    outcome = mapAttrs structure_names (
      removeAttrs structures [
        "boot"
        "channels"
        "desktop"
        "kernel"
        "shell"
      ]
    );
    expectation = {
      applications = [ "application" ];
      generation = [
        "account_record"
        "activation_mount"
        "activation_work"
        "command_extension"
        "configuration_file"
        "host_names"
        "managed_directory"
        "membership"
        "privileged_program"
        "service_account"
      ];
      permission = [
        "realization"
        "work"
      ];
      secrets = [ "offer" ];
      security = [ "authentication" ];
      storage = [
        "persisted_directory"
        "persisted_file"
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

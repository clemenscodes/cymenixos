{
  core,
  packages,
}: let
  plan_program = packages.callPackage ../../nix/flake/packages/plan {};
  transition_program = packages.callPackage ../../nix/flake/packages/transition {};
  plan_file = import ./plan_file {inherit packages plan_program;};
  adapter_arguments = {inherit core packages plan_file transition_program;};
  adapter_directory = ../../adapter;
  adapters = builtins.mapAttrs (port_name: _:
    builtins.mapAttrs (tool_name: _: import (adapter_directory + "/${port_name}/${tool_name}") adapter_arguments)
    (builtins.readDir (adapter_directory + "/${port_name}")))
  (builtins.readDir adapter_directory);
  domain = core.composition {
    machine_extensions = [
      core.startup.extension
      core.services.extension
      core.storage.extension
      core.identity.extension
      core.hardware.extension
      core.generation.extension
    ];
    account_extensions = [core.login.extension];
  };
  machine_assembly = import ../../application/machine_assembly {inherit core;};
  port_interface = outcome: port_name: let
    entries = builtins.filter (entry: entry.port_name == port_name) outcome.machine.manifest;
  in
    if entries == []
    then null
    else outcome.machine.interfaces.${(builtins.head entries).digest};
  shell = "${packages.bashInteractive}/bin/bash";
  account_records = configuration:
    [
      {
        name = "root";
        home = "/root";
        inherit shell;
        identifier = 0;
      }
    ]
    ++ map (account_name: {
      name = account_name;
      home = "/home/${account_name}";
      inherit shell;
      password_file = (configuration.accounts.${account_name}.login or {}).password_file or null;
    }) (builtins.attrNames (configuration.accounts or {}));
  generation_selection = configuration: manifest:
    adapters.generation.linux {
      accounts = builtins.toJSON (account_records configuration);
      inherit manifest;
    };
in {
  inherit adapters domain plan_program transition_program;
  machine = configuration: let
    draft = machine_assembly {
      inherit domain;
      configuration = configuration // {generation = generation_selection configuration "[]";};
    };
    manifest = builtins.toJSON (builtins.filter (entry: entry.port_name != core.generation.ports.generation.name) (draft.machine.manifest or []));
    outcome = machine_assembly {
      inherit domain;
      configuration = configuration // {generation = generation_selection configuration manifest;};
    };
  in
    if outcome.errors != []
    then {inherit (outcome) errors;}
    else {
      inherit (outcome) errors;
      inherit outcome;
      generation = port_interface outcome core.generation.ports.generation.name;
      bootloader = port_interface outcome core.startup.ports.bootloader.name;
    };
  disk_image = packages.callPackage ./disk_image {};
}

{
  core,
  packages,
}: let
  plan_program = packages.callPackage ../../nix/flake/packages/plan {};
  plan_file = import ./plan_file {inherit packages plan_program;};
  adapter_arguments = {inherit core packages plan_file;};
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
  };
  machine_assembly = import ../../application/machine_assembly {inherit core;};
  port_interface = outcome: port_name: let
    entries = builtins.filter (entry: entry.port_name == port_name) outcome.machine.manifest;
  in
    if entries == []
    then null
    else outcome.machine.interfaces.${(builtins.head entries).digest};
in {
  inherit adapters domain plan_program;
  machine = configuration: let
    outcome = machine_assembly {
      inherit domain;
      configuration = configuration // {generation = adapters.generation.linux {};};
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

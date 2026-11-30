{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) readFile;
  inherit (packages)
    coreutils
    gnused
    writeShellApplication
    ;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (core) process;
  binder_file = {
    path = "/etc/gbinder.d/waydroid.conf";
    source = "${./foreign_code/waydroid.conf}";
  };
  directories = [
    { path = "/var/lib/waydroid"; }
    { path = "/var/lib/misc"; }
  ];
in
adapter {
  port = ports.flavors.virtualization.android;
  name = "waydroid";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.startup.kernel
    ports.flavors.network.protection.firewall
    ports.flavors.base.hierarchy
  ];
  settings = structure "waydroid" {
    package = structure.field type.derivation {
      default = packages.waydroid-nftables;
    };
  };
  implementation =
    { node, settings, ... }:
    let
      waydroid = settings.package;
      inherit (node.display) density size;
      start_program = writeShellApplication {
        name = "waydroid-container-start";
        runtimeInputs = [
          coreutils
          gnused
          waydroid
        ];
        text = readFile ./container_start.sh;
      };
      display_arguments = map toString [
        density
        size.width
        size.height
      ];
      start_executable = "${start_program}/bin/waydroid-container-start";
      container_service = {
        name = "waydroid";
        log.name = "waydroid";
        invocation = process.invocation start_executable display_arguments;
      };
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [ container_service ];
        })
        (contribution ports.flavors.services.message_bus {
          providers = [ waydroid ];
        })
        (contribution ports.flavors.startup.kernel {
          parameters = [ "psi=1" ];
        })
        (contribution ports.flavors.network.protection.firewall {
          bridges = [ "waydroid0" ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ waydroid ];
          configuration_files = [ binder_file ];
          inherit directories;
        })
      ];
    };
}

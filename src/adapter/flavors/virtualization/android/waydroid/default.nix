{ cymenixos, ... }:
let
  inherit (builtins)
    head
    readFile
    replaceStrings
    split
    ;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    coreutils
    gnused
    writeShellApplication
    ;
  binder_file = {
    path = "/etc/gbinder.d/waydroid.conf";
    source = "${./foreign_code/waydroid.conf}";
  };
  directories = [
    { path = "/var/lib/waydroid"; }
    { path = "/var/lib/misc"; }
  ];
  language_tag =
    locale:
    let
      language = head (split "[.@]" locale.language_tag);
    in
    replaceStrings [ "_" ] [ "-" ] language;
  region_path = name: [
    "region"
    name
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
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      waydroid = settings.package;
      inherit (node.display) density size;
      locale_concern = cymenixos.concern {
        port = ports.flavors.identity.locale;
        interface = dependencies.locale;
        exception = node.region.locale;
        path = region_path "locale";
      };
      time_zone_concern = cymenixos.concern {
        port = ports.flavors.identity.time_zone;
        interface = dependencies.time_zone;
        exception = node.region.time_zone;
        path = region_path "time_zone";
      };
      locale = locale_concern.value;
      time_zone = time_zone_concern.value;
      locale_argument = if locale == null then "" else language_tag locale;
      time_zone_argument = if time_zone == null then "" else time_zone.name;
      start_program = writeShellApplication {
        name = "waydroid-container-start";
        runtimeInputs = [
          coreutils
          gnused
          waydroid
        ];
        text = readFile ./container_start.sh;
      };
      container_arguments = map toString [
        density
        size.width
        size.height
        locale_argument
        time_zone_argument
      ];
      start_executable = "${start_program}/bin/waydroid-container-start";
      container_service = {
        name = "waydroid";
        log.name = "waydroid";
        invocation = process.invocation start_executable container_arguments;
      };
    in
    {
      errors = locale_concern.errors ++ time_zone_concern.errors;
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

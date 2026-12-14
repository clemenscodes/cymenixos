{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (cymenixos)
    adapter
    ports
    process
    type
    ;
  inherit (cymenixos.packages) lib nsncd;
  inherit (lib) makeLibraryPath optionalAttrs unique;
  cache_invocation = process.invocation "${nsncd}/bin/nsncd" [ ];
in
adapter {
  port = ports.flavors.base.name_service.cache;
  name = "nsncd";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "root"
  ];
  required_realizations = [ "root" ];
  dependencies.realizations.name_service = type.realizations "name_service" channels.name_service;
  implementation =
    { dependencies, ... }:
    let
      receptions = cymenixos.linux.offer_values dependencies.realizations.name_service;
      modules = unique (field_values [ "modules" ] receptions);
      library_environment = optionalAttrs (modules != [ ]) {
        LD_LIBRARY_PATH = makeLibraryPath modules;
      };
      service = {
        name = "name_service_cache";
        log.name = "name_service_cache";
        invocation = cache_invocation // {
          environment = library_environment;
        };
      };
    in
    {
      interface.realization = {
        services = [ { services = [ service ]; } ];
        root = [ { directories = [ { path = "/run/nscd"; } ]; } ];
      };
    };
}

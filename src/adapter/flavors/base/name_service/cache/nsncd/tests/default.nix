{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    head
    ;
  nsncd = cymenixos.tree.nodes."flavors/base/name_service/cache".adapters.nsncd;
  module = name: {
    type = "derivation";
    outPath = "/${name}";
  };
  outcome =
    modules:
    nsncd.implementation {
      dependencies.realizations.name_service = [
        {
          path = [ "provider" ];
          entry_names = { };
          value = { inherit modules; };
        }
      ];
    };
  channel_value =
    modules: channel: head (outcome modules).interface.realization.${channel};
  cache_service = modules: head (channel_value modules "services").services;
in
[
  {
    name = "nsncd offers the channels services and root";
    outcome = nsncd.realizations;
    expectation = [
      "services"
      "root"
    ];
  }
  {
    name = "nsncd runs as the service name_service_cache with its log";
    outcome =
      let
        service = cache_service [ ];
      in
      {
        inherit (service) name log;
        program = baseNameOf service.invocation.program;
      };
    expectation = {
      name = "name_service_cache";
      log.name = "name_service_cache";
      program = "nsncd";
    };
  }
  {
    name = "nsncd loads every module it receives once";
    outcome =
      (cache_service [
        (module "nss-mdns")
        (module "nss-mdns")
        (module "nss-ldap")
      ]).invocation.environment;
    expectation.LD_LIBRARY_PATH = "/nss-mdns/lib:/nss-ldap/lib";
  }
  {
    name = "nsncd without a module states no path of libraries";
    outcome = attrNames (cache_service [ ]).invocation.environment;
    expectation = [ ];
  }
  {
    name = "nsncd retains the directory of its socket";
    outcome = (channel_value [ ] "root").directories;
    expectation = [ { path = "/run/nscd"; } ];
  }
]

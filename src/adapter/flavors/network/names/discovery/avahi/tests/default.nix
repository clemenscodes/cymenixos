{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    concatStringsSep
    filter
    head
    match
    tail
    ;
  node_path = "flavors/network/names/discovery";
  avahi = cymenixos.tree.nodes.${node_path}.adapters.avahi;
  implementation = avahi.implementation {
    node.publications = [ "addresses" ];
    settings = { };
    dependencies = { };
    contributions = [ ];
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  receiver_name = contribution: concatStringsSep "." contribution.receiver.path;
  receiver_contribution =
    receiver:
    let
      receiver_presence = contribution: receiver_name contribution == receiver;
    in
    (head (filter receiver_presence implementation.contributions)).value;
  hierarchy = receiver_contribution "flavors.base.hierarchy";
  init_work = receiver_contribution "flavors.startup.init";
  inherit (init_work) services;
  cache_service = head (tail services);
  cache_library = cache_service.invocation.environment.LD_LIBRARY_PATH;
  service_name = service: service.name;
  service_program = service: baseNameOf service.invocation.program;
  argument_text = argument: argument.text;
in
[
  {
    name = "an avahi contributes to four receivers";
    outcome = map receiver_name implementation.contributions;
    expectation = [
      "flavors.startup.init"
      "flavors.services.message_bus"
      "flavors.network.protection.firewall"
      "flavors.base.hierarchy"
    ];
  }
  {
    name = "an avahi runs its daemon and the cache of names as services";
    outcome = map service_name services;
    expectation = [
      "avahi"
      "name_service_cache"
    ];
  }
  {
    name = "the daemon of an avahi reads its configuration file and logs to its service";
    outcome = {
      program = service_program (head services);
      arguments = map argument_text (head services).invocation.arguments;
    };
    expectation = {
      program = "avahi-daemon";
      arguments = [ "--file=/etc/avahi/avahi-daemon.conf" ];
    };
  }
  {
    name = "the cache of names of an avahi loads the library of mDNS";
    outcome = match ".*-nss-mdns-.*/lib" cache_library != null;
    expectation = true;
  }
  {
    name = "an avahi opens the port 5353 of UDP in the firewall";
    outcome =
      (receiver_contribution "flavors.network.protection.firewall").openings;
    expectation = [
      {
        protocol = "user_datagram_protocol";
        port = 5353;
      }
    ];
  }
  {
    name = "an avahi resolves host names through mDNS and keeps its account";
    outcome = {
      inherit (hierarchy) host_names service_accounts directories;
      files = map (file: file.path) hierarchy.configuration_files;
    };
    expectation = {
      host_names.sources = [ "mdns4_minimal [NOTFOUND=return]" ];
      service_accounts = [ { name = "avahi"; } ];
      directories = [
        { path = "/run/nscd"; }
        { path = "/etc/avahi/services"; }
      ];
      files = [ "/etc/avahi/avahi-daemon.conf" ];
    };
  }
  {
    name = "avahi starts only once the system bus runs and finds the mDNS module of NSS itself";
    outcome =
      let
        daemon_service = head services;
      in
      {
        dependencies = map (port: port.key) daemon_service.dependencies;
        library = daemon_service.invocation.environment.LD_LIBRARY_PATH;
      };
    expectation = {
      dependencies = [ "flavors.(flavor).services.message_bus" ];
      library = cache_library;
    };
  }
]

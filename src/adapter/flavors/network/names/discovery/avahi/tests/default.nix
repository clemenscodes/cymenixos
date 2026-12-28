{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    baseNameOf
    filter
    head
    isString
    match
    split
    ;
  node_path = "flavors/network/names/discovery";
  avahi = cymenixos.tree.nodes.${node_path}.adapters.avahi;
  discovery = cymenixos.tree.nodes.${node_path}.port;
  inherit (cymenixos) filling;
  filled_node =
    value:
    filling {
      type = discovery.settings;
      inherit value;
    };
  inherit (cymenixos.packages.lib.generators) toINI;
  text_packages = cymenixos.packages // {
    formats.ini = _: { generate = _: value: toINI { } value; };
  };
  avahi_text = import ../. {
    cymenixos = cymenixos // {
      packages = text_packages;
    };
  };
  text_outcome =
    node_settings: adapter_settings:
    avahi_text.implementation {
      node = filled_node node_settings;
      settings = filling {
        type = avahi.settings;
        value = adapter_settings;
      };
      dependencies = { };
      collection = { };
      entries = { };
      manifest = { };
      context = { };
    };
  outcome_value = outcome: channel: head outcome.interface.realization.${channel};
  configuration_lines =
    node_settings: adapter_settings:
    let
      outcome = text_outcome node_settings adapter_settings;
      root_files = (outcome_value outcome "root").configuration_files;
      inherit (head root_files) source;
      lines = filter isString (split "\n" source);
      setting_presence = line: match "[a-z0-9-]+=.*" line != null;
    in
    filter setting_presence lines;
  implementation = avahi.implementation {
    node = filled_node { publications = [ "addresses" ]; };
    settings = filling {
      type = avahi.settings;
      value = { };
    };
    dependencies = { };
    collection = { };
    entries = { };
    manifest = { };
    context = { };
  };
  realization_value = outcome_value implementation;
  root_work = realization_value "root";
  init_work = realization_value "services";
  inherit (init_work) services;
  service_name = service: service.name;
  service_program = service: baseNameOf service.invocation.program;
  argument_text = argument: argument.text;
in
[
  {
    name = "an avahi offers its realization in six channels";
    outcome = attrNames implementation.interface.realization;
    expectation = [
      "bus"
      "firewall"
      "name_service"
      "probes"
      "root"
      "services"
    ];
  }
  {
    name = "an avahi runs its daemon alone as a service";
    outcome = map service_name services;
    expectation = [ "avahi" ];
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
    name = "an avahi hands the cache of names the module of mDNS";
    outcome = map (
      module: match ".*-(nss-mdns)-.*" "${module}"
    ) (realization_value "name_service").modules;
    expectation = [ [ "nss-mdns" ] ];
  }
  {
    name = "an avahi opens the port 5353 of UDP in the firewall";
    outcome = (realization_value "firewall").openings;
    expectation = [
      {
        protocol = "user_datagram_protocol";
        port = 5353;
      }
    ];
  }
  {
    name = "an avahi resolves host names through mDNS and retains its account";
    outcome = {
      inherit (root_work) host_names service_accounts directories;
      files = map (file: file.path) root_work.configuration_files;
    };
    expectation = {
      host_names.sources = [ "mdns4_minimal [NOTFOUND=return]" ];
      service_accounts = [ { name = "avahi"; } ];
      directories = [ { path = "/etc/avahi/services"; } ];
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
        library =
          match ".*-nss-mdns-.*/lib" daemon_service.invocation.environment.LD_LIBRARY_PATH
          != null;
      };
    expectation = {
      dependencies = [ "flavors.(flavor).services.message_bus" ];
      library = true;
    };
  }
  {
    name = "an avahi publishes the host name alone and serves every interface by default";
    outcome = configuration_lines { } { };
    expectation = [
      "disable-publishing=no"
      "disable-user-service-publishing=yes"
      "publish-addresses=no"
      "publish-domain=no"
      "publish-hinfo=no"
      "publish-workstation=no"
      "enable-reflector=no"
      "allow-point-to-point=no"
      "browse-domains="
      "domain-name=local"
      "use-ipv4=yes"
      "use-ipv6=yes"
    ];
  }
  {
    name = "declared publications, domains, protocols and interfaces reach the configuration";
    outcome = configuration_lines {
      publications = [
        "domain"
        "workstation"
      ];
      reflection = true;
      domains = {
        name = "home";
        browsing = [ "example.org" ];
      };
      protocols = [ "internet_protocol_version_4" ];
      interfaces = [
        "eth0"
        "wlan0"
      ];
    } { point_to_point = true; };
    expectation = [
      "disable-publishing=no"
      "disable-user-service-publishing=yes"
      "publish-addresses=no"
      "publish-domain=yes"
      "publish-hinfo=no"
      "publish-workstation=yes"
      "enable-reflector=yes"
      "allow-interfaces=eth0,wlan0"
      "allow-point-to-point=yes"
      "browse-domains=example.org"
      "domain-name=home"
      "use-ipv4=yes"
      "use-ipv6=no"
    ];
  }
  {
    name = "an avahi of declared interfaces opens the port of mDNS on them alone";
    outcome =
      (outcome_value (text_outcome {
        interfaces = [ "eth0" ];
      } { }) "firewall").openings;
    expectation = [
      {
        protocol = "user_datagram_protocol";
        port = 5353;
        interface = "eth0";
      }
    ];
  }
]

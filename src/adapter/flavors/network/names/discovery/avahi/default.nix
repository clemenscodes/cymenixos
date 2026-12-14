{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep elem;
  inherit (cymenixos.packages.lib) optionalAttrs;
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.packages)
    avahi
    formats
    nssmdns
    ;
  ini = formats.ini { };
  boolean_text = value: if value then "yes" else "no";
  daemon_program = "${avahi}/bin/avahi-daemon";
  bus_work = {
    providers = [ avahi ];
  };
  daemon_arguments = [ "--file=/etc/avahi/avahi-daemon.conf" ];
  services = [
    {
      name = "avahi";
      log.name = "avahi";
      invocation = process.invocation daemon_program daemon_arguments // {
        environment.LD_LIBRARY_PATH = "${nssmdns}/lib";
      };
      dependencies = [ ports.flavors.services.message_bus ];
    }
  ];
  process_probe = cymenixos.linux.probe {
    name = "avahi";
    expectation = "avahi-daemon running";
    text = "pgrep --quiet --full avahi-daemon";
  };
in
adapter {
  port = ports.flavors.network.names.discovery;
  name = "avahi";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "probes"
    "services"
    "bus"
    "firewall"
    "name_service"
    "root"
  ];
  required_realizations = [
    "bus"
    "name_service"
    "root"
  ];
  settings = structure "avahi" {
    point_to_point = structure.field type.boolean { default = false; };
  };
  implementation =
    { node, settings, ... }:
    let
      inherit (node) domains interfaces protocols;
      publication_text =
        publication: boolean_text (elem publication node.publications);
      account_service_publication = elem "account_services" node.publications;
      withholding_text = boolean_text (!account_service_publication);
      protocol_text = protocol: boolean_text (elem protocol protocols);
      interface_attributes = optionalAttrs (interfaces != [ ]) {
        allow-interfaces = concatStringsSep "," interfaces;
      };
      configuration = ini.generate "avahi-daemon.conf" {
        publish = {
          disable-publishing = "no";
          disable-user-service-publishing = withholding_text;
          publish-addresses = publication_text "addresses";
          publish-domain = publication_text "domain";
          publish-hinfo = publication_text "hardware_information";
          publish-workstation = publication_text "workstation";
        };
        reflector.enable-reflector = boolean_text node.reflection;
        server = {
          allow-point-to-point = boolean_text settings.point_to_point;
          browse-domains = concatStringsSep "," domains.browsing;
          domain-name = domains.name;
          use-ipv4 = protocol_text "internet_protocol_version_4";
          use-ipv6 = protocol_text "internet_protocol_version_6";
        }
        // interface_attributes;
      };
      opening_interfaces = if interfaces == [ ] then [ null ] else interfaces;
      discovery_opening =
        interface:
        {
          protocol = "user_datagram_protocol";
          port = 5353;
        }
        // optionalAttrs (interface != null) { inherit interface; };
    in
    {
      interface.realization = {
        probes = [ { probes = [ process_probe ]; } ];
        services = [ { inherit services; } ];
        bus = [ bus_work ];
        firewall = [
          {
            openings = map discovery_opening opening_interfaces;
          }
        ];
        name_service = [
          {
            modules = [ nssmdns ];
          }
        ];
        root = [
          {
            programs = [
              avahi
              nssmdns
            ];
            service_accounts = [ { name = "avahi"; } ];
            groups = [ "netdev" ];
            host_names.sources = [ "mdns4_minimal [NOTFOUND=return]" ];
            directories = [ { path = "/etc/avahi/services"; } ];
            configuration_files = [
              {
                path = "/etc/avahi/avahi-daemon.conf";
                source = "${configuration}";
              }
            ];
          }
        ];
      };
    };
}

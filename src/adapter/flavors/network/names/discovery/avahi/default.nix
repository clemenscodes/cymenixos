{ cymenixos, ... }:
let
  inherit (builtins) elem;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    ;
  inherit (cymenixos.packages)
    avahi
    formats
    nsncd
    nssmdns
    ;
  ini = formats.ini { };
  boolean_text = value: if value then "yes" else "no";
  daemon_program = "${avahi}/bin/avahi-daemon";
  bus_work = {
    providers = [ avahi ];
  };
  daemon_arguments = [ "--file=/etc/avahi/avahi-daemon.conf" ];
  cache_invocation = process.invocation "${nsncd}/bin/nsncd" [ ];
  services = [
    {
      name = "avahi";
      log.name = "avahi";
      invocation = process.invocation daemon_program daemon_arguments // {
        environment.LD_LIBRARY_PATH = "${nssmdns}/lib";
      };
      dependencies = [ ports.flavors.services.message_bus ];
    }
    {
      name = "name_service_cache";
      log.name = "name_service_cache";
      invocation = cache_invocation // {
        environment.LD_LIBRARY_PATH = "${nssmdns}/lib";
      };
    }
  ];
in
adapter {
  port = ports.flavors.network.names.discovery;
  name = "avahi";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.services.message_bus
    ports.flavors.network.protection.firewall
    ports.flavors.base.hierarchy
  ];
  implementation =
    { node, ... }:
    let
      account_service_publication = elem "account_services" node.publications;
      withholding_text = boolean_text (!account_service_publication);
      address_publication = elem "addresses" node.publications;
      configuration = ini.generate "avahi-daemon.conf" {
        publish = {
          disable-publishing = "no";
          disable-user-service-publishing = withholding_text;
          publish-addresses = boolean_text address_publication;
          publish-domain = "no";
          publish-hinfo = "no";
          publish-workstation = "no";
        };
        reflector.enable-reflector = "no";
        server = {
          allow-point-to-point = "no";
          browse-domains = "";
          domain-name = "local";
          use-ipv4 = "yes";
          use-ipv6 = "yes";
        };
      };
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init { inherit services; })
        (contribution ports.flavors.services.message_bus bus_work)
        (contribution ports.flavors.network.protection.firewall {
          openings = [
            {
              protocol = "user_datagram_protocol";
              port = 5353;
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [
            avahi
            nssmdns
          ];
          service_accounts = [ { name = "avahi"; } ];
          groups = [ "netdev" ];
          host_names.sources = [ "mdns4_minimal [NOTFOUND=return]" ];
          directories = [
            { path = "/run/nscd"; }
            { path = "/etc/avahi/services"; }
          ];
          configuration_files = [
            {
              path = "/etc/avahi/avahi-daemon.conf";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}

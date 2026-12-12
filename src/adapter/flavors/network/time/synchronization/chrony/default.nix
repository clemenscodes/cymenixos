{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages.lib) optional;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    ;
  inherit (cymenixos.packages) chrony coreutils writeText;
  burst_options = {
    initial = [ "iburst" ];
    absence = [ ];
  };
  authentication_options = {
    absence = [ ];
    network_time_security = [ "nts" ];
  };
  server_line =
    server:
    concatStringsSep " " (
      [
        server.kind
        server.name
      ]
      ++ burst_options.${server.burst}
      ++ authentication_options.${server.authentication}
    );
  step_lines =
    step:
    let
      threshold = cymenixos.process.seconds_text step.threshold;
    in
    optional (step != null) "makestep ${threshold} ${toString step.limit}";
  clock_lines = hardware_clock: optional hardware_clock.synchronization "rtcsync";
  client_line = network: "allow ${network}";
  client_opening = networks: {
    protocol = "user_datagram_protocol";
    port = 123;
    sources = networks;
  };
  daemon_arguments = [
    "-d"
    "-u"
    "chrony"
    "-f"
    "/etc/chrony.conf"
  ];
  state_arguments = [
    "--directory"
    "--owner=chrony"
    "--mode=0750"
    "/var/lib/chrony"
    "/run/chrony"
  ];
  install_program = "${coreutils}/bin/install";
  state_invocation = process.invocation install_program state_arguments;
  daemon_program = "${chrony}/bin/chronyd";
  daemon_invocation = process.invocation daemon_program daemon_arguments;
  state_step = process.step "clock_state" state_invocation {
    predecessors = [ "activation" ];
  };
in
adapter {
  port = ports.flavors.network.time.synchronization;
  name = "chrony";
  receivers = [
    ports.flavors.startup.init
    ports.flavors.base.hierarchy
    ports.flavors.network.protection.firewall
  ];
  implementation =
    { node, ... }:
    let
      client_networks = node.clients.networks;
      configuration_lines =
        map server_line node.servers
        ++ [
          "driftfile /var/lib/chrony/drift"
          "ntsdumpdir /var/lib/chrony"
        ]
        ++ step_lines node.step
        ++ clock_lines node.hardware_clock
        ++ map client_line client_networks;
      firewall_contributions = optional (client_networks != [ ]) (
        contribution ports.flavors.network.protection.firewall {
          openings = [ (client_opening client_networks) ];
        }
      );
      configuration = writeText "chrony.conf" (
        concatStringsSep "\n" configuration_lines + "\n"
      );
    in
    {
      contributions = [
        (contribution ports.flavors.startup.init {
          services = [
            {
              name = "chrony";
              log.name = "chrony";
              invocation = daemon_invocation;
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          programs = [ chrony ];
          service_accounts = [
            {
              name = "chrony";
              home = "/var/lib/chrony";
            }
          ];
          configuration_files = [
            {
              path = "/etc/chrony.conf";
              source = "${configuration}";
            }
          ];
          steps.transition = [ state_step ];
        })
      ]
      ++ firewall_contributions;
    };
}

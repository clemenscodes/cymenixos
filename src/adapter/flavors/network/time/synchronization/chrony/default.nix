{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages.lib) getExe optional;
  inherit (cymenixos)
    adapter
    ports
    process
    ;
  inherit (cymenixos.packages)
    callPackage
    chrony
    coreutils
    writeText
    ;
  server_line =
    server:
    concatStringsSep " " (
      [
        server.kind
        server.name
      ]
      ++ optional server.burst "iburst"
      ++ optional (server.authentication == "network_time_security") "nts"
    );
  correction_lines =
    clock_correction:
    let
      threshold = cymenixos.process.seconds_text clock_correction.threshold;
    in
    optional (
      clock_correction != null
    ) "makestep ${threshold} ${toString clock_correction.limit}";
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
    "--group=chrony"
    "--mode=0750"
    "/var/lib/chrony"
    "/run/chrony"
  ];
  install_program = "${coreutils}/bin/install";
  state_invocation = process.invocation install_program state_arguments;
  daemon_program = "${chrony}/bin/chronyd";
  daemon_invocation = process.invocation daemon_program daemon_arguments;
  clock_record = callPackage ./clock_record { };
  recording_service = {
    name = "clock_record";
    invocation = process.invocation (getExe clock_record.recording) [
      clock_record.directory
    ];
  };
  restoration_invocation = process.invocation (getExe clock_record.restoration) [
    clock_record.directory
  ];
in
adapter {
  port = ports.flavors.network.time.synchronization;
  name = "chrony";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "services"
    "root"
    "persistence"
    "drivers"
    "firewall"
  ];
  required_realizations = [ "root" ];
  implementation =
    { node, ... }:
    let
      client_networks = node.clients.networks;
      correction_presence = node.clock_correction != null;
      configuration_lines =
        map server_line node.servers
        ++ [
          "driftfile /var/lib/chrony/drift"
          "ntsdumpdir /var/lib/chrony"
        ]
        ++ correction_lines node.clock_correction
        ++ clock_lines node.hardware_clock
        ++ map client_line client_networks;
      firewall_realizations = optional (client_networks != [ ]) {
        openings = [ (client_opening client_networks) ];
      };
      configuration = writeText "chrony.conf" (
        concatStringsSep "\n" configuration_lines + "\n"
      );
    in
    {
      interface.realization = {
        services = [
          {
            services = [
              {
                name = "chrony";
                log.name = "chrony";
                invocation = daemon_invocation;
              }
            ]
            ++ optional correction_presence recording_service;
          }
        ];
        root = [
          {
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
            directories = optional correction_presence {
              path = clock_record.directory;
            };
            phases = {
              transition = [ state_invocation ];
              release = optional correction_presence restoration_invocation;
            };
          }
        ];
        persistence = [
          {
            directories = [
              {
                path = "/var/lib/chrony";
                mode = "0750";
              }
            ]
            ++ optional correction_presence {
              path = clock_record.directory;
              mode = "0755";
            };
          }
        ];
        drivers = optional correction_presence {
          modules.start = [ "rtc_cmos" ];
        };
        firewall = firewall_realizations;
      };
    };
}

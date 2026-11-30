{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatStringsSep;
  inherit (packages) chrony coreutils writeText;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  server_line = server: "pool ${server} iburst";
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
  ];
  implementation =
    { node, ... }:
    let
      configuration = writeText "chrony.conf" ''
        ${concatStringsSep "\n" (map server_line node.servers)}
        driftfile /var/lib/chrony/drift
        ntsdumpdir /var/lib/chrony
        makestep 1.0 3
        rtcsync
      '';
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
      ];
    };
}

{ cymenixos, ... }:
let
  inherit (cymenixos.packages) busybox writeText;
  inherit (cymenixos.packages.lib) escapeShellArg;
  inherit (cymenixos)
    adapter
    ports
    process
    ;
in
adapter {
  port = ports.flavors.identity.host_name;
  name = "linux";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "root"
    "probes"
  ];
  required_realizations = [ "root" ];
  implementation =
    { node, ... }:
    let
      inherit (node) name;
      host_name_file = writeText "hostname" "${name}\n";
      hosts_file = writeText "hosts" ''
        127.0.0.2 ${name}
      '';
      host_name_invocation = process.invocation "${busybox}/bin/hostname" [
        name
      ];
      host_name_probe = cymenixos.linux.probe {
        name = "host_name";
        expectation = "host name ${name}";
        text = ''
          host_name=$(cat /proc/sys/kernel/hostname)
          if [ "$host_name" != ${escapeShellArg name} ]; then
            echo "probe: host name $host_name"
            exit 1
          fi
        '';
      };
    in
    {
      interface.realization = {
        probes = [ { probes = [ host_name_probe ]; } ];
        root = [
          {
            configuration_files = [
              {
                path = "/etc/hostname";
                source = "${host_name_file}";
              }
            ];
            host_names.tables = [ "${hosts_file}" ];
            phases.transition = [
              host_name_invocation
            ];
          }
        ];
      };
    };
}

{ cymenixos, ... }:
let
  inherit (cymenixos.packages) busybox writeText;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    ;
in
adapter {
  port = ports.flavors.identity.host_name;
  name = "linux";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    { node, ... }:
    let
      inherit (node) name;
      host_name_file = writeText "hostname" "${name}\n";
      hosts_file = writeText "hosts" ''
        127.0.0.1 localhost
        ::1 localhost
        127.0.0.2 ${name}
      '';
      host_name_step = process.step "host_name" (process.invocation
        "${busybox}/bin/hostname"
        [ name ]
      ) { };
      loopback_step = process.step "loopback" (process.invocation "${busybox}/bin/ip"
        [
          "link"
          "set"
          "dev"
          "lo"
          "up"
        ]
      ) { };
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          configuration_files = [
            {
              path = "/etc/hostname";
              source = "${host_name_file}";
            }
          ];
          host_names.tables = [ "${hosts_file}" ];
          steps.transition = [
            host_name_step
            loopback_step
          ];
        })
      ];
    };
}

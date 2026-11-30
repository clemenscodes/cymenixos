{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages)
    lib
    openresolv
    writeShellApplication
    writeText
    ;
  inherit (lib) concatMapStrings;
  inherit (core.module_system) adapter contribution;
  inherit (core) process;
  record_program = "${openresolv}/bin/resolvconf";
  configuration = writeText "resolvconf.conf" ''
    interface_order='lo lo[0-9]*'
    resolv_conf_options='edns0'
  '';
  nameserver_line = nameserver: "nameserver ${nameserver}\n";
in
adapter {
  port = ports.flavors.network.names.resolution;
  name = "openresolv";
  receivers = [ ports.flavors.base.hierarchy ];
  implementation =
    { node, ... }:
    let
      nameserver_lines = concatMapStrings nameserver_line node.nameservers;
      nameserver_record = writeText "nameservers" nameserver_lines;
      registration_script = writeShellApplication {
        name = "register-nameservers";
        runtimeInputs = [ openresolv ];
        text = ''
          resolvconf -m 1 -a static < "${nameserver_record}"
        '';
      };
      registration_program = "${registration_script}/bin/register-nameservers";
      record_invocation =
        if node.nameservers == [ ] then
          process.invocation record_program [
            "-d"
            "static"
            "-f"
          ]
        else
          process.invocation registration_program [ ];
      nameserver_step = process.step "machine_nameservers" record_invocation {
        predecessors = [ "activation" ];
      };
    in
    {
      interface = { inherit record_program; };
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ openresolv ];
          configuration_files = [
            {
              path = "/etc/resolvconf.conf";
              source = "${configuration}";
            }
          ];
          steps.transition = [ nameserver_step ];
        })
      ];
    };
}

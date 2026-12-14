{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    process
    ;
  inherit (cymenixos.packages)
    lib
    openresolv
    writeShellApplication
    writeText
    ;
  inherit (lib) concatMapStrings;
  resolvconf_program = "${openresolv}/bin/resolvconf";
  configuration = writeText "resolvconf.conf" ''
    interface_order='lo lo[0-9]*'
    resolv_conf_options='edns0'
  '';
  nameserver_line = nameserver: "nameserver ${nameserver}\n";
  addition_script = writeShellApplication {
    name = "resolution-record-addition";
    runtimeInputs = [ openresolv ];
    text = ''
      while IFS= read -r address; do
        printf 'nameserver %s\n' "$address"
      done | resolvconf -a "$1"
    '';
  };
  removal_script = writeShellApplication {
    name = "resolution-record-removal";
    runtimeInputs = [ openresolv ];
    text = ''
      resolvconf -f -d "$1"
    '';
  };
  record = {
    addition = "${addition_script}/bin/resolution-record-addition";
    removal = "${removal_script}/bin/resolution-record-removal";
  };
in
adapter {
  port = ports.flavors.network.names.resolution;
  name = "openresolv";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "root"
    "name_resolution"
  ];
  required_realizations = [ "root" ];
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
          process.invocation resolvconf_program [
            "-d"
            "static"
            "-f"
          ]
        else
          process.invocation registration_program [ ];
    in
    {
      interface = {
        inherit record;
        realization.name_resolution = [ { inherit resolvconf_program; } ];
        realization.root = [
          {
            programs = [ openresolv ];
            configuration_files = [
              {
                path = "/etc/resolvconf.conf";
                source = "${configuration}";
              }
            ];
            phases.transition = [ record_invocation ];
          }
        ];
      };
    };
}

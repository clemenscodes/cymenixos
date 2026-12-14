{ cymenixos, ... }:
let
  inherit (cymenixos) adapter ports;
  inherit (cymenixos.packages) fuse3 writeText;
  sharing_lines = {
    account = "#user_allow_other";
    machine = "user_allow_other";
  };
  mount_program = "/usr/bin/fusermount3";
  privileged_programs = [
    {
      path = mount_program;
      source = "${fuse3.bin}/bin/fusermount3";
    }
  ];
in
adapter {
  port = ports.flavors.base.userspace_file_systems;
  name = "fuse";
  kernel_interfaces = [ "linux" ];
  realizations = [
    "root"
    "early"
  ];
  required_realizations = [ "root" ];
  implementation =
    { node, ... }:
    let
      sharing_line = sharing_lines.${node.mount_sharing};
      configuration = writeText "fuse.conf" ''
        ${sharing_line}
        mount_max = 1000
      '';
    in
    {
      interface = {
        commands.unmounting = "${mount_program} --unmount";
        realization = {
          root = [
            {
              programs = [ fuse3 ];
              inherit privileged_programs;
              configuration_files = [
                {
                  path = "/etc/fuse.conf";
                  source = "${configuration}";
                }
              ];
            }
          ];
          early = [ { modules.start = [ "fuse" ]; } ];
        };
      };
    };
}

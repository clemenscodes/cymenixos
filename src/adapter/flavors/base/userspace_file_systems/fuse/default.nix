{ cymenixos, ... }:
let
  inherit (cymenixos) adapter contribution ports;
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
  receivers = [
    ports.flavors.base.hierarchy
    ports.flavors.startup.initramfs
  ];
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
      interface.commands.unmounting = "${mount_program} --unmount";
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [ fuse3 ];
          inherit privileged_programs;
          configuration_files = [
            {
              path = "/etc/fuse.conf";
              source = "${configuration}";
            }
          ];
        })
        (contribution ports.flavors.startup.initramfs {
          modules.start = [ "fuse" ];
        })
      ];
    };
}

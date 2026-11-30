{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages) fuse fuse3 writeText;
  inherit (core.module_system) adapter contribution;
  sharing_lines = {
    account = "#user_allow_other";
    machine = "user_allow_other";
  };
  privileged_programs = [
    {
      path = "/usr/bin/fusermount";
      source = "${fuse.bin}/bin/fusermount";
    }
    {
      path = "/usr/bin/fusermount3";
      source = "${fuse3.bin}/bin/fusermount3";
    }
  ];
in
adapter {
  port = ports.flavors.base.userspace_file_systems;
  name = "fuse";
  receivers = [ ports.flavors.base.hierarchy ];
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
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [
            fuse
            fuse3
          ];
          inherit privileged_programs;
          configuration_files = [
            {
              path = "/etc/fuse.conf";
              source = "${configuration}";
            }
          ];
        })
      ];
    };
}

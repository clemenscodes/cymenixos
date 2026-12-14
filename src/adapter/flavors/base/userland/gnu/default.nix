{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    ports
    process
    structure
    ;
  inherit (cymenixos.linux.structures.generation) configuration_file;
  inherit (cymenixos.packages)
    acl
    attr
    bashInteractive
    bzip2
    coreutils-full
    cpio
    diffutils
    findutils
    gawk
    getconf
    getent
    gnugrep
    gnupatch
    gnused
    gnutar
    gzip
    kmod
    less
    libcap
    ncurses
    procps
    shadow
    time
    util-linux
    which
    xz
    zstd
    ;
  coreutils_program = name: "${coreutils-full}/bin/${name}";
  privileged_program = path: source: { inherit path source; };
  capability_program = path: source: capabilities: {
    inherit path source capabilities;
    mode = "0755";
  };
in
adapter {
  port = ports.flavors.base.userland;
  name = "gnu";
  kernel_interfaces = [ "linux" ];
  realizations = [ "userland" ];
  settings = structure "gnu" {
    configuration_files = structure.list_field configuration_file;
  };
  implementation =
    { node, settings, ... }:
    {
      interface.realization.userland = [
        {
          shell = {
            program = "${bashInteractive}/bin/sh";
            login = {
              default_path = "/bin/bash";
              paths = [
                "/bin/sh"
                "/bin/bash"
                "/usr/bin/bash"
              ];
            };
            refusal = "/usr/bin/nologin";
          };
          packages = [
            bashInteractive
            coreutils-full
            util-linux
            procps
            gnused
            gnugrep
            findutils
            shadow
            kmod
            gawk
            diffutils
            gnupatch
            gnutar
            cpio
            gzip
            bzip2
            xz
            zstd
            less
            which
            time
            acl
            attr
            libcap
            ncurses
            getconf
            getent
          ]
          ++ node.programs;
          inherit (settings) configuration_files;
          privileged_programs = [
            (privileged_program "/usr/bin/mount" "${util-linux.bin}/bin/mount")
            (privileged_program "/usr/bin/umount" "${util-linux.bin}/bin/umount")
            (privileged_program "/usr/bin/su" "${shadow.su}/bin/su")
            (privileged_program "/usr/bin/newgrp" "${shadow}/bin/newgrp")
            (privileged_program "/usr/bin/sg" "${shadow}/bin/sg")
            (capability_program "/usr/bin/newuidmap" "${shadow}/bin/newuidmap"
              "cap_setuid+ep"
            )
            (capability_program "/usr/bin/newgidmap" "${shadow}/bin/newgidmap"
              "cap_setgid+ep"
            )
          ];
          commands = {
            memory_mount = process.invocation "${util-linux}/bin/mount" [
              "--types"
              "tmpfs"
              "tmpfs"
            ];
            directory_creation = process.invocation (coreutils_program "mkdir") [
              "--parents"
            ];
          };
        }
      ];
    };
}

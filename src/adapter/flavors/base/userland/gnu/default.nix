{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (packages)
    bashInteractive
    coreutils-full
    findutils
    gnugrep
    gnused
    kmod
    procps
    shadow
    util-linux
    ;
  inherit (core.module_system) adapter;
  inherit (core) process;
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
  implementation = _: {
    interface = {
      shell = {
        program = "${bashInteractive}/bin/sh";
        login_paths = [
          "/bin/sh"
          "/bin/bash"
          "/usr/bin/bash"
        ];
        refusal = "${shadow}/bin/nologin";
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
      ];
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
        marker = process.invocation (coreutils_program "true") [ ];
      };
    };
  };
}

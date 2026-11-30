{ platform }:
let
  inherit (builtins)
    baseNameOf
    elemAt
    filter
    map
    match
    parseDrvName
    ;
  inherit (platform.tree.ports.flavors.base) userland;
  adapter = platform.tree.nodes."flavors/base/userland".adapters.gnu;
  inherit (adapter.implementation { }) interface;
  inherit (interface) commands shell;
  program_name = program: (parseDrvName program.name).name;
  argument_text = argument: argument.text;
  command_record = command: {
    program = baseNameOf command.program;
    arguments = map argument_text command.arguments;
  };
  privileged_program =
    path:
    let
      path_match = program: program.path == path;
      matching = filter path_match interface.privileged_programs;
    in
    elemAt matching 0;
  store_pattern = "/nix/store/[a-z0-9]+-bash-interactive-[0-9a-z.]+/bin/sh";
  nologin_pattern = "/nix/store/[a-z0-9]+-shadow-[0-9.]+/bin/nologin";
in
[
  {
    name = "the gnu userland fills the port of the userland";
    outcome = adapter.port.key;
    expectation = userland.key;
  }
  {
    name = "the gnu userland contributes to no port";
    outcome = adapter.receivers;
    expectation = [ ];
  }
  {
    name = "the shell at bin sh of the gnu userland is bash";
    outcome = match store_pattern shell.program;
    expectation = [ ];
  }
  {
    name = "the gnu userland names bash at its paths as a login shell";
    outcome = shell.login_paths;
    expectation = [
      "/bin/sh"
      "/bin/bash"
      "/usr/bin/bash"
    ];
  }
  {
    name = "an account of a service logs in to nologin of shadow";
    outcome = match nologin_pattern shell.refusal;
    expectation = [ ];
  }
  {
    name = "the packages of the gnu userland are the base of the hierarchy";
    outcome = map program_name interface.packages;
    expectation = [
      "bash-interactive"
      "coreutils-full"
      "util-linux"
      "procps"
      "gnused"
      "gnugrep"
      "findutils"
      "shadow"
      "kmod"
    ];
  }
  {
    name = "the gnu userland mounts a file system in memory with util linux";
    outcome = command_record commands.memory_mount;
    expectation = {
      program = "mount";
      arguments = [
        "--types"
        "tmpfs"
        "tmpfs"
      ];
    };
  }
  {
    name = "the gnu userland creates a directory with its parents";
    outcome = command_record commands.directory_creation;
    expectation = {
      program = "mkdir";
      arguments = [ "--parents" ];
    };
  }
  {
    name = "the gnu userland marks a point of a plan with true";
    outcome = command_record commands.marker;
    expectation = {
      program = "true";
      arguments = [ ];
    };
  }
  {
    name = "seven programs of the gnu userland are privileged";
    outcome = map (program: program.path) interface.privileged_programs;
    expectation = [
      "/usr/bin/mount"
      "/usr/bin/umount"
      "/usr/bin/su"
      "/usr/bin/newgrp"
      "/usr/bin/sg"
      "/usr/bin/newuidmap"
      "/usr/bin/newgidmap"
    ];
  }
  {
    name = "newuidmap has the capability to set the identifier of a user";
    outcome = (privileged_program "/usr/bin/newuidmap").capabilities;
    expectation = "cap_setuid+ep";
  }
  {
    name = "newgidmap has the capability to set the identifier of a group";
    outcome = (privileged_program "/usr/bin/newgidmap").capabilities;
    expectation = "cap_setgid+ep";
  }
  {
    name = "mount states no mode and no capability of its own";
    outcome = removeAttrs (privileged_program "/usr/bin/mount") [ "source" ];
    expectation = {
      path = "/usr/bin/mount";
    };
  }
  {
    name = "the privileged source of su is the program su of its package";
    outcome = baseNameOf (privileged_program "/usr/bin/su").source;
    expectation = "su";
  }
]

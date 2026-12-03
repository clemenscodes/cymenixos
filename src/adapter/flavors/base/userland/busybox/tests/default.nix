{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    map
    match
    parseDrvName
    ;
  inherit (cymenixos.tree.ports.flavors.base) userland;
  adapter = cymenixos.tree.nodes."flavors/base/userland".adapters.busybox;
  inherit (adapter.implementation { }) interface;
  inherit (interface) commands shell;
  program_name = program: (parseDrvName program.name).name;
  argument_text = argument: argument.text;
  command_record = command: {
    program = baseNameOf command.program;
    arguments = map argument_text command.arguments;
  };
  store_pattern = name: "/nix/store/[a-z0-9]+-busybox-[0-9.]+/bin/${name}";
in
[
  {
    name = "busybox fills the port of the userland";
    outcome = adapter.port.key;
    expectation = userland.key;
  }
  {
    name = "busybox contributes to no port";
    outcome = adapter.receivers;
    expectation = [ ];
  }
  {
    name = "the shell at bin sh is the shell of busybox";
    outcome = match (store_pattern "sh") shell.program;
    expectation = [ ];
  }
  {
    name = "busybox names bin sh alone as a login shell";
    outcome = shell.login.paths;
    expectation = [ "/bin/sh" ];
  }
  {
    name = "an account of a service logs in to nologin of the hierarchy, no path of the store";
    outcome = shell.refusal;
    expectation = "/usr/bin/nologin";
  }
  {
    name = "busybox is the one package of its userland";
    outcome = map program_name interface.packages;
    expectation = [ "busybox" ];
  }
  {
    name = "busybox makes no program privileged";
    outcome = interface.privileged_programs;
    expectation = [ ];
  }
  {
    name = "busybox mounts a file system in memory with its short options";
    outcome = command_record commands.memory_mount;
    expectation = {
      program = "mount";
      arguments = [
        "-t"
        "tmpfs"
        "tmpfs"
      ];
    };
  }
  {
    name = "busybox creates a directory with its parents";
    outcome = command_record commands.directory_creation;
    expectation = {
      program = "mkdir";
      arguments = [ "-p" ];
    };
  }
  {
    name = "busybox marks a point of a plan with true";
    outcome = command_record commands.marker;
    expectation = {
      program = "true";
      arguments = [ ];
    };
  }
  {
    name = "an account of the busybox userland logs in with /bin/sh of the hierarchy";
    outcome = shell.login.default_path;
    expectation = "/bin/sh";
  }
]

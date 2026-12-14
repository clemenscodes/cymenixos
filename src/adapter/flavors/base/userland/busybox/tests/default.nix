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
  node.programs = [ ];
  settings.configuration_files = [ ];
  stated_file = {
    path = "/etc/greeting";
    source = "/nix/store/a-greeting";
  };
  stated_node.programs = [ cymenixos.packages.hello ];
  stated_settings.configuration_files = [ stated_file ];
  userland_work =
    arguments:
    builtins.head (adapter.implementation arguments).interface.realization.userland;
  interface = userland_work { inherit node settings; };
  stated_interface = userland_work {
    node = stated_node;
    settings = stated_settings;
  };
  base_packages = map program_name interface.packages;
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
    name = "busybox offers the userland of the interface linux";
    outcome = adapter.realizations;
    expectation = [ "userland" ];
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
    name = "an account of a service logs in to nologin of the root, no path of the store";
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
    name = "busybox adds the programs and the configuration files of its settings";
    outcome = {
      packages = map program_name stated_interface.packages;
      inherit (stated_interface) configuration_files;
    };
    expectation = {
      packages = base_packages ++ [ "hello" ];
      configuration_files = [ stated_file ];
    };
  }
  {
    name = "busybox states no configuration file of its own";
    outcome = interface.configuration_files;
    expectation = [ ];
  }
  {
    name = "an account of the busybox userland logs in with /bin/sh of the root";
    outcome = shell.login.default_path;
    expectation = "/bin/sh";
  }
]

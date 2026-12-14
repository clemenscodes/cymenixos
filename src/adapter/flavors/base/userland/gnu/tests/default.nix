{ cymenixos, ... }:
let
  inherit (builtins)
    baseNameOf
    elemAt
    filter
    map
    match
    parseDrvName
    ;
  inherit (cymenixos.tree.ports.flavors.base) userland;
  adapter = cymenixos.tree.nodes."flavors/base/userland".adapters.gnu;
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
  privileged_program =
    path:
    let
      path_match = program: program.path == path;
      matching = filter path_match interface.privileged_programs;
    in
    elemAt matching 0;
  store_pattern = "/nix/store/[a-z0-9]+-bash-interactive-[0-9a-z.]+/bin/sh";
in
[
  {
    name = "the gnu userland fills the port of the userland";
    outcome = adapter.port.key;
    expectation = userland.key;
  }
  {
    name = "the gnu userland offers the userland of the interface linux";
    outcome = adapter.realizations;
    expectation = [ "userland" ];
  }
  {
    name = "the shell at bin sh of the gnu userland is bash";
    outcome = match store_pattern shell.program;
    expectation = [ ];
  }
  {
    name = "the gnu userland names bash at its paths as a login shell";
    outcome = shell.login.paths;
    expectation = [
      "/bin/sh"
      "/bin/bash"
      "/usr/bin/bash"
    ];
  }
  {
    name = "an account of a service logs in to nologin of the root, no path of the store";
    outcome = shell.refusal;
    expectation = "/usr/bin/nologin";
  }
  {
    name = "the packages of the gnu userland are the base of the root";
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
      "gawk"
      "diffutils"
      "patch"
      "gnutar"
      "cpio"
      "gzip"
      "bzip2"
      "xz"
      "zstd"
      "less"
      "which"
      "time"
      "acl"
      "attr"
      "libcap"
      "ncurses"
      "getconf-glibc"
      "getent-glibc"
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
    name = "the gnu userland adds the programs and the configuration files of its settings";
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
    name = "the gnu userland states no configuration file of its own";
    outcome = interface.configuration_files;
    expectation = [ ];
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
  {
    name = "an account of the gnu userland logs in with /bin/bash of the root";
    outcome = shell.login.default_path;
    expectation = "/bin/bash";
  }
]

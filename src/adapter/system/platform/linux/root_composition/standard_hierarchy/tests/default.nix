{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    filter
    map
    parseDrvName
    ;
  standard = import ../. { inherit cymenixos; };
  link_pair = link: [
    link.path
    link.target
  ];
  program_name = program: (parseDrvName program.name).name;
in
[
  {
    name = "the programs of the standard hierarchy are the loader alone";
    outcome = map program_name standard.programs;
    expectation = [
      "glibc-loader"
      "glibc-loader"
    ];
  }
  {
    name = "the programs of a generation live in six directories";
    outcome = standard.program_directories;
    expectation = [
      "bin"
      "lib"
      "lib32"
      "libexec"
      "share"
      "include"
    ];
  }
  {
    name = "the merged usr links bin, sbin, lib and lib64 into usr";
    outcome = map link_pair (
      filter (
        link:
        link.target != "/run" && link.target != "/run/lock" && link.path != "/etc/mtab"
      ) standard.links
    );
    expectation = [
      [
        "/bin"
        "usr/bin"
      ]
      [
        "/sbin"
        "usr/bin"
      ]
      [
        "/lib"
        "usr/lib"
      ]
      [
        "/lib64"
        "usr/lib"
      ]
      [
        "/usr/sbin"
        "bin"
      ]
      [
        "/usr/lib64"
        "lib"
      ]
    ];
  }
  {
    name = "the table of mounts is the one of the kernel";
    outcome = map link_pair (
      filter (link: link.path == "/etc/mtab") standard.links
    );
    expectation = [
      [
        "/etc/mtab"
        "../proc/self/mounts"
      ]
    ];
  }
  {
    name = "the directories for the runtime link into the directory run";
    outcome = map link_pair (
      filter (
        link: link.target == "/run" || link.target == "/run/lock"
      ) standard.links
    );
    expectation = [
      [
        "/var/run"
        "/run"
      ]
      [
        "/var/lock"
        "/run/lock"
      ]
    ];
  }
  {
    name = "the public directories name the root and the local tree";
    outcome = {
      configuration_directory = elemAt standard.public_directories 0;
      local_source = filter (
        directory: directory == "/usr/local/src"
      ) standard.public_directories;
      count = builtins.length standard.public_directories;
    };
    expectation = {
      configuration_directory = "/etc";
      local_source = [ "/usr/local/src" ];
      count = 22;
    };
  }
  {
    name = "the files of network data are the services, protocols and rpc";
    outcome = map (file: file.path) standard.data_files;
    expectation = [
      "/etc/services"
      "/etc/protocols"
      "/etc/rpc"
      "/etc/host.conf"
      "/etc/netgroup"
    ];
  }
  {
    name = "the release files name the operating system";
    outcome = map (file: file.path) standard.release_files;
    expectation = [
      "/etc/os-release"
      "/etc/lsb-release"
    ];
  }
]

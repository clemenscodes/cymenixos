{ platform, ... }:
let
  inherit (builtins)
    concatStringsSep
    elemAt
    map
    parseDrvName
    ;
  adapter =
    platform.tree.nodes."flavors/base/userspace_file_systems".adapters.fuse;
  node_for = mount_sharing: { inherit mount_sharing; };
  outcome =
    mount_sharing: adapter.implementation { node = node_for mount_sharing; };
  contributions = mount_sharing: (outcome mount_sharing).contributions;
  hierarchy = mount_sharing: (elemAt (contributions mount_sharing) 0).value;
  inherit (hierarchy "account") privileged_programs;
  files = mount_sharing: (hierarchy mount_sharing).configuration_files;
  configuration_source = mount_sharing: (elemAt (files mount_sharing) 0).source;
in
[
  {
    name = "fuse contributes to the hierarchy alone";
    outcome = map (
      contribution: concatStringsSep "." contribution.receiver.path
    ) (outcome "account").contributions;
    expectation = [ "flavors.base.hierarchy" ];
  }
  {
    name = "fuse brings both generations of its program as programs";
    outcome =
      map (program: (parseDrvName program.name).name)
        (hierarchy "account").programs;
    expectation = [
      "fuse"
      "fuse"
    ];
  }
  {
    name = "fuse places its two privileged programs below the usr";
    outcome = map (program: program.path) privileged_programs;
    expectation = [
      "/usr/bin/fusermount"
      "/usr/bin/fusermount3"
    ];
  }
  {
    name = "fuse states one configuration file";
    outcome = map (file: file.path) (hierarchy "machine").configuration_files;
    expectation = [ "/etc/fuse.conf" ];
  }
  {
    name = "a sharing with the machine changes the configuration";
    outcome = configuration_source "account" == configuration_source "machine";
    expectation = false;
  }
]

{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    head
    map
    parseDrvName
    ;
  adapter =
    cymenixos.tree.nodes."flavors/base/userspace_file_systems".adapters.fuse;
  node_for = mount_sharing: { inherit mount_sharing; };
  outcome =
    mount_sharing: adapter.implementation { node = node_for mount_sharing; };
  realization = mount_sharing: (outcome mount_sharing).interface.realization;
  root_work = mount_sharing: head (realization mount_sharing).root;
  inherit (root_work "account") privileged_programs;
  files = mount_sharing: (root_work mount_sharing).configuration_files;
  configuration_source = mount_sharing: (elemAt (files mount_sharing) 0).source;
in
[
  {
    name = "fuse offers the channel root and its module at the start in the channel early";
    outcome = adapter.realizations;
    expectation = [
      "root"
      "early"
    ];
  }
  {
    name = "fuse loads the module of the kernel fuse at the start, so /dev/fuse exists";
    outcome = (head (realization "account").early).modules.start;
    expectation = [ "fuse" ];
  }
  {
    name = "fuse brings libfuse 3 as its program, since nixpkgs removed libfuse 2";
    outcome =
      map (program: (parseDrvName program.name).name)
        (root_work "account").programs;
    expectation = [ "fuse" ];
  }
  {
    name = "fuse places its privileged program below the usr";
    outcome = map (program: program.path) privileged_programs;
    expectation = [ "/usr/bin/fusermount3" ];
  }
  {
    name = "fuse states one configuration file";
    outcome = map (file: file.path) (root_work "machine").configuration_files;
    expectation = [ "/etc/fuse.conf" ];
  }
  {
    name = "a sharing with the machine changes the configuration";
    outcome = configuration_source "account" == configuration_source "machine";
    expectation = false;
  }
  {
    name = "fuse unmounts through its privileged program at the path of the root";
    outcome = (outcome "account").interface.commands.unmounting;
    expectation = "/usr/bin/fusermount3 --unmount";
  }
]

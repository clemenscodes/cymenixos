{ core }:
let
  inherit (builtins) head;
  ports = {
    system.storage.shares = {
      key = "system.storage.shares.(share)";
      dependencies = { };
    };
    flavors.startup.initramfs = {
      key = "flavors.(flavor).startup.initramfs";
      dependencies = { };
    };
  };
  nine_p = import ../. {
    inherit core ports;
    packages.util-linux = "/util-linux";
  };
  outcome = nine_p.implementation {
    node = {
      mount_point = "/mnt/host";
      tag = "host";
    };
  };
  initramfs_work = (head outcome.contributions).value;
  receiver_key = contribution: contribution.receiver.key;
  argument_text = argument: argument.text;
  step = head initramfs_work.steps.root;
in
[
  {
    name = "a nine_p belongs to the shares and reaches the initramfs";
    outcome = {
      port = nine_p.port.key;
      inherit (nine_p) name;
      receivers = map (receiver: receiver.key) nine_p.receivers;
    };
    expectation = {
      port = "system.storage.shares.(share)";
      name = "nine_p";
      receivers = [ "flavors.(flavor).startup.initramfs" ];
    };
  }
  {
    name = "a nine_p has no settings";
    outcome = nine_p.settings.fields;
    expectation = { };
  }
  {
    name = "the initramfs loads the modules of the protocol 9p over virtio";
    outcome = initramfs_work.modules.start;
    expectation = [
      "9p"
      "9pnet_virtio"
    ];
  }
  {
    name = "a share is the only contribution, and it reaches the initramfs";
    outcome = map receiver_key outcome.contributions;
    expectation = [ "flavors.(flavor).startup.initramfs" ];
  }
  {
    name = "the mount of a share runs after the root and below /mnt-root";
    outcome = {
      inherit (step) name predecessors;
      program = step.invocation.program;
      arguments = map argument_text step.invocation.arguments;
    };
    expectation = {
      name = "mount /mnt/host";
      predecessors = [ "root" ];
      program = "/util-linux/bin/mount";
      arguments = [
        "--mkdir"
        "--types"
        "9p"
        "--options"
        "trans=virtio,version=9p2000.L,ro,msize=1048576"
        "host"
        "/mnt-root/mnt/host"
      ];
    };
  }
]

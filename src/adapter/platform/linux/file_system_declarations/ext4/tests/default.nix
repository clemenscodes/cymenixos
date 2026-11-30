{ core }:
let
  inherit (builtins) elemAt head;
  ports.flavors = {
    startup.initramfs.key = "flavors.(flavor).startup.initramfs";
    base.hierarchy.key = "flavors.(flavor).base.hierarchy";
  };
  lib = {
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
  };
  declaration = import ../. {
    inherit core ports;
    packages = {
      inherit lib;
      util-linux = "/util-linux";
    };
  };
  plain_device = {
    path = "PARTUUID=5f39a1fb";
    step = null;
  };
  opened_device = {
    path = "/dev/mapper/system-vault";
    step = "unlocking system-vault";
  };
  outcome =
    {
      mount_point,
      options ? [ ],
      device ? plain_device,
    }:
    declaration.implementation {
      node = { inherit mount_point options; };
      inherit device;
    };
  receiver_keys =
    result: map (contribution: contribution.receiver.key) result.contributions;
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  root = outcome { mount_point = "/"; };
  data = outcome { mount_point = "/data"; };
in
[
  {
    name = "the declaration of ext4 reaches the initramfs and the hierarchy";
    outcome = map (receiver: receiver.key) declaration.receivers;
    expectation = [
      "flavors.(flavor).startup.initramfs"
      "flavors.(flavor).base.hierarchy"
    ];
  }
  {
    name = "the interface of an ext4 states its device and its mount point";
    outcome = data.interface;
    expectation = {
      format = "ext4";
      device = "PARTUUID=5f39a1fb";
      mount_point = "/data";
      subvolumes = { };
    };
  }
  {
    name = "an ext4 on the root reaches the initramfs alone";
    outcome = receiver_keys root;
    expectation = [ "flavors.(flavor).startup.initramfs" ];
  }
  {
    name = "an ext4 elsewhere reaches the hierarchy alone";
    outcome = receiver_keys data;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "an ext4 without a mount point contributes nothing";
    outcome = (outcome { mount_point = null; }).contributions;
    expectation = [ ];
  }
  {
    name = "the initramfs loads ext4 and mounts the root behind the resumption";
    outcome =
      let
        work = (head root.contributions).value;
      in
      {
        modules = work.modules.start;
        steps = map step_record work.steps.root;
      };
    expectation = {
      modules = [ "ext4" ];
      steps = [
        {
          name = "root";
          predecessors = [ "resumption" ];
          program = "/util-linux/bin/mount";
          arguments = [
            "--types"
            "ext4"
            "PARTUUID=5f39a1fb"
            "/mnt-root"
          ];
        }
      ];
    };
  }
  {
    name = "the mount of the root retries until its device appears";
    outcome = (head (head root.contributions).value.steps.root).retry;
    expectation = core.storage.device_retry;
  }
  {
    name = "the mount of the root waits for the step that opens its device";
    outcome =
      (head
        (head
          (outcome {
            mount_point = "/";
            device = opened_device;
          }).contributions
        ).value.steps.root
      ).predecessors;
    expectation = [
      "resumption"
      "unlocking system-vault"
    ];
  }
  {
    name = "the options of an ext4 join into one argument";
    outcome =
      let
        result = outcome {
          mount_point = "/data";
          options = [
            "noatime"
            "discard"
          ];
        };
      in
      map step_record (head result.contributions).value.steps.start;
    expectation = [
      {
        name = "mount /data";
        predecessors = [ "activation" ];
        program = "/util-linux/bin/mount";
        arguments = [
          "--mkdir"
          "--types"
          "ext4"
          "--options"
          "noatime,discard"
          "PARTUUID=5f39a1fb"
          "/data"
        ];
      }
    ];
  }
  {
    name = "the mount of another directory retries too";
    outcome = (elemAt (head data.contributions).value.steps.start 0).retry;
    expectation = core.storage.device_retry;
  }
]

{ cymenixos, ... }:
let
  inherit (builtins)
    catAttrs
    elemAt
    head
    match
    ;
  ports = {
    system.storage = {
      pools.partitions.filesystem = {
        key = "system.storage.pools.(pool).partitions.(partition).filesystem";
        dependencies = { };
      };
      unlocking.key = "system.storage.unlocking";
      key = "system.storage";
    };
    flavors.startup.initramfs.key = "flavors.(flavor).startup.initramfs";
  };
  lib.optional = condition: element: if condition then [ element ] else [ ];
  squashfs = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lib;
        busybox = "/busybox";
        coreutils = "/coreutils";
        squashfsTools = "/squashfs-tools";
        writeShellApplication = application: { outPath = application.text; };
        util-linux = "/util-linux";
      };
    };
  };
  medium_device = {
    path = "/media/live/partitions/root";
    step = "medium live";
  };
  outcome =
    {
      mount_point ? null,
      root ? "root",
      setting_values ? { },
    }:
    squashfs.implementation {
      node = {
        inherit mount_point;
        options = [ ];
      };
      settings = cymenixos.filling {
        type = squashfs.settings;
        value = setting_values;
      };
      entries = {
        pool = "live";
        partition = "root";
      };
      entry_path = [ ];
      dependencies = {
        pool.devices.root = medium_device;
        pool.partitions = [
          {
            name = "root";
            identifier = "partitions/root";
          }
        ];
        partitions.entries.root.encryption = "plaintext";
        unlocking = null;
        storage.root = {
          pool = "live";
          partition = root;
          volume = null;
        };
      };
    };
  root_outcome = outcome { };
  stated_outcome = outcome {
    setting_values = {
      memory = {
        size = "4G";
        mode = "0700";
      };
      compression = "xz";
    };
  };
  memory_arguments =
    result:
    (step_record (head (head result.contributions).value.steps.root)).arguments;
  root_contribution = head root_outcome.contributions;
  root_steps = root_contribution.value.steps.root;
  step_record = step: {
    inherit (step) name predecessors;
    arguments = catAttrs "text" step.invocation.arguments;
  };
  descriptions =
    arguments: map cymenixos.error.description (outcome arguments).errors;
in
[
  {
    name = "a squashfs belongs to the file system of a partition";
    outcome = {
      port = squashfs.port.key;
      inherit (squashfs) name;
      receivers = map (receiver: receiver.key) squashfs.receivers;
    };
    expectation = {
      port = "system.storage.pools.(pool).partitions.(partition).filesystem";
      name = "squashfs";
      receivers = [ "flavors.(flavor).startup.initramfs" ];
    };
  }
  {
    name = "the squashfs the root names is the device of its partition at /";
    outcome = {
      inherit (root_outcome.interface) format device mount_point;
    };
    expectation = {
      format = "squashfs";
      device = "/media/live/partitions/root";
      mount_point = "/";
    };
  }
  {
    name = "the root is an overlay of the squashfs below a layer in memory";
    outcome = map step_record root_steps;
    expectation = [
      {
        name = "root memory";
        predecessors = [ "resumption" ];
        arguments = [
          "--mkdir"
          "--types"
          "tmpfs"
          "--options"
          "mode=0755,size=95%"
          "tmpfs"
          "/layers/memory"
        ];
      }
      {
        name = "root layers";
        predecessors = [ "root memory" ];
        arguments = [
          "-c"
          (
            "/coreutils/bin/mkdir --parents /layers/memory/upper /layers/memory/work\n"
            + "if [ -d /layers/seed ]; then\n"
            + "  /coreutils/bin/cp --archive /layers/seed/. /layers/memory/upper/\n"
            + "fi"
          )
        ];
      }
      {
        name = "root image";
        predecessors = [
          "resumption"
          "medium live"
        ];
        arguments = [
          "--mkdir"
          "--types"
          "squashfs"
          "--options"
          "loop,ro"
          "/media/live/partitions/root"
          "/layers/image"
        ];
      }
      {
        name = "root";
        predecessors = [
          "root layers"
          "root image"
        ];
        arguments = [
          "--types"
          "overlay"
          "--options"
          (
            "lowerdir=/layers/image,upperdir=/layers/memory/upper,"
            + "workdir=/layers/memory/work"
          )
          "overlay"
          "/mnt-root"
        ];
      }
    ];
  }
  {
    name = "the root loads the loop device, squashfs and the overlay";
    outcome = root_contribution.value.modules.start;
    expectation = [
      "loop"
      "squashfs"
      "overlay"
    ];
  }
  {
    name = "the image of the root is retried while its device is not there";
    outcome = (elemAt root_steps 2).retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "a squashfs mounted nowhere contributes nothing";
    outcome = (outcome { root = "state"; }).contributions;
    expectation = [ ];
  }
  {
    name = "a squashfs at a mount point beside the root is an error";
    outcome = descriptions {
      root = "state";
      mount_point = "/srv";
    };
    expectation = [
      (
        "mount_point: expected a squashfs that is the root or mounted "
        + "nowhere, found the mount point /srv"
      )
    ];
  }
  {
    name = "the writer of a squashfs replaces its file with every file owned by root";
    outcome =
      let
        writer_pattern =
          ".*mksquashfs \"[$]directory\" \"[$]file\" "
          + "-noappend -comp zstd -all-root.*";
      in
      match writer_pattern root_outcome.interface.writer != null;
    expectation = true;
  }
  {
    name = "the memory and the compression a machine declares reach the root and the writer";
    outcome = {
      memory = memory_arguments stated_outcome;
      writer = match ".*-comp xz .*" stated_outcome.interface.writer != null;
    };
    expectation = {
      memory = [
        "--mkdir"
        "--types"
        "tmpfs"
        "--options"
        "mode=0700,size=4G"
        "tmpfs"
        "/layers/memory"
      ];
      writer = true;
    };
  }
]

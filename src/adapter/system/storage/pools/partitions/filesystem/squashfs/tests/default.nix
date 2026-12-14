{ cymenixos, ... }:
let
  inherit (builtins)
    catAttrs
    elemAt
    genList
    head
    match
    tail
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
  medium_device.path = "/media/live/partitions/root";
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
        partitions.entries.root.encryption = false;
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
    (invocation_record (head (head result.interface.realization.early).phases.root))
    .arguments;
  root_work = head root_outcome.interface.realization.early;
  root_invocations = root_work.phases.root;
  invocation_record = invocation: {
    arguments = catAttrs "text" invocation.arguments;
  };
  descriptions =
    arguments: map cymenixos.error.description (outcome arguments).errors;
in
[
  {
    name = "a squashfs belongs to the file system of a partition";
    outcome = {
      port = squashfs.port.key;
      inherit (squashfs) name realizations kernel_interfaces;
    };
    expectation = {
      port = "system.storage.pools.(pool).partitions.(partition).filesystem";
      name = "squashfs";
      realizations = [ "early" ];
      kernel_interfaces = [ "linux" ];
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
    outcome = map invocation_record (genList (elemAt root_invocations) 4);
    expectation = [
      {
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
    name =
      "the image and the layer in memory move below the run directory of the new root once the"
      + " overlay is mounted";
    outcome =
      map (invocation: tail (tail (invocation_record invocation).arguments))
        [
          (elemAt root_invocations 4)
          (elemAt root_invocations 5)
        ];
    expectation = [
      [
        "layer-handoff"
        "/layers/image"
        "/mnt-root/run/layers/image"
      ]
      [
        "layer-handoff"
        "/layers/memory"
        "/mnt-root/run/layers/memory"
      ]
    ];
  }
  {
    name = "the root loads the loop device, squashfs and the overlay";
    outcome = root_work.modules.start;
    expectation = [
      "loop"
      "squashfs"
      "overlay"
    ];
  }
  {
    name = "the image of the root is retried while its device is not there";
    outcome = (elemAt root_invocations 2).retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "a squashfs mounted nowhere offers nothing to the initramfs";
    outcome = (outcome { root = "state"; }).interface.realization.early;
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

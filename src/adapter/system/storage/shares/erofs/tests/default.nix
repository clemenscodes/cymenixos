{ cymenixos, ... }:
let
  inherit (builtins)
    catAttrs
    concatStringsSep
    elemAt
    genList
    head
    tail
    ;
  overlay_options = concatStringsSep "," [
    "lowerdir=/layers/shares/store/share"
    "upperdir=/layers/shares/store/memory/upper"
    "workdir=/layers/shares/store/memory/work"
  ];
  inherit (cymenixos) type;
  retry = {
    attempts = 3;
    interval = 1;
  };
  ports = {
    system.storage.shares.key = "system.storage.shares.(share)";
    flavors.startup.initramfs.key = "flavors.(flavor).startup.initramfs";
  };
  erofs = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      storage.device_retry = retry;
      packages = {
        coreutils = "/coreutils";
        util-linux = "/util-linux";
      };
    };
  };
  work =
    memory_writes:
    let
      outcome = erofs.implementation {
        node = {
          mount_point = "/nix/store";
          tag = "store";
        };
        settings = { inherit memory_writes; };
      };
    in
    head outcome.interface.realization.early;
  invocation_record = invocation: {
    retry = invocation.retry or null;
    arguments = catAttrs "text" invocation.arguments;
  };
  invocation_records =
    memory_writes: map invocation_record (work memory_writes).phases.completion;
  setting_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = erofs.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a share of EROFS offers the channel early of linux";
    outcome = {
      inherit (erofs) realizations kernel_interfaces;
    };
    expectation = {
      realizations = [ "early" ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "a share refuses every write by default";
    outcome = setting_errors { };
    expectation = [ ];
  }
  {
    name = "writes to memory that are no boolean are a mismatch";
    outcome = setting_errors { memory_writes = "disk"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a share that refuses writes is mounted read only below the root";
    outcome = {
      modules = (work false).modules.start;
      invocations = invocation_records false;
    };
    expectation = {
      modules = [ "erofs" ];
      invocations = [
        {
          inherit retry;
          arguments = [
            "--mkdir"
            "--types"
            "erofs"
            "--options"
            "ro"
            "LABEL=store"
            "/mnt-root/nix/store"
          ];
        }
      ];
    };
  }
  {
    name =
      "the share and its layer in memory move below the run directory of the new root once"
      + " the overlay is mounted";
    outcome = map (record: tail (tail record.arguments)) [
      (elemAt (invocation_records true) 4)
      (elemAt (invocation_records true) 5)
    ];
    expectation = [
      [
        "layer-handoff"
        "/layers/shares/store/share"
        "/mnt-root/run/layers/shares/store/share"
      ]
      [
        "layer-handoff"
        "/layers/shares/store/memory"
        "/mnt-root/run/layers/shares/store/memory"
      ]
    ];
  }
  {
    name = "a share that takes its writes in memory is an overlay below memory";
    outcome = {
      modules = (work true).modules.start;
      invocations = genList (elemAt (invocation_records true)) 4;
    };
    expectation = {
      modules = [
        "erofs"
        "overlay"
      ];
      invocations = [
        {
          inherit retry;
          arguments = [
            "--mkdir"
            "--types"
            "erofs"
            "--options"
            "ro"
            "LABEL=store"
            "/layers/shares/store/share"
          ];
        }
        {
          retry = null;
          arguments = [
            "--mkdir"
            "--types"
            "tmpfs"
            "--options"
            "mode=0755"
            "tmpfs"
            "/layers/shares/store/memory"
          ];
        }
        {
          retry = null;
          arguments = [
            "--parents"
            "/layers/shares/store/memory/upper"
            "/layers/shares/store/memory/work"
          ];
        }
        {
          retry = null;
          arguments = [
            "--mkdir"
            "--types"
            "overlay"
            "--options"
            overlay_options
            "overlay"
            "/mnt-root/nix/store"
          ];
        }
      ];
    };
  }
]

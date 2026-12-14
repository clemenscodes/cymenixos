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
  ports = {
    system.storage.shares.key = "system.storage.shares.(share)";
    flavors.startup.initramfs.key = "flavors.(flavor).startup.initramfs";
  };
  nine_p = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        coreutils = "/coreutils";
        util-linux = "/util-linux";
      };
    };
  };
  work =
    memory_writes:
    let
      outcome = nine_p.implementation {
        node = {
          mount_point = "/nix/store";
          tag = "store";
        };
        settings = { inherit memory_writes; };
      };
    in
    head outcome.interface.realization.early;
  invocation_record = invocation: {
    arguments = catAttrs "text" invocation.arguments;
  };
  invocation_records =
    memory_writes: map invocation_record (work memory_writes).phases.completion;
  setting_errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = nine_p.settings;
        inherit value;
      }
    );
in
[
  {
    name = "a share of 9P offers the channel early of linux";
    outcome = {
      inherit (nine_p) realizations kernel_interfaces;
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
      modules = [
        "9p"
        "9pnet_virtio"
      ];
      invocations = [
        {
          arguments = [
            "--mkdir"
            "--types"
            "9p"
            "--options"
            "trans=virtio,version=9p2000.L,ro,msize=1048576,cache=loose"
            "store"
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
        "9p"
        "9pnet_virtio"
        "overlay"
      ];
      invocations = [
        {
          arguments = [
            "--mkdir"
            "--types"
            "9p"
            "--options"
            "trans=virtio,version=9p2000.L,ro,msize=1048576,cache=loose"
            "store"
            "/layers/shares/store/share"
          ];
        }
        {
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
          arguments = [
            "--parents"
            "/layers/shares/store/memory/upper"
            "/layers/shares/store/memory/work"
          ];
        }
        {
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

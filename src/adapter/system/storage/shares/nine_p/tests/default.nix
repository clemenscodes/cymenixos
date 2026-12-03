{ cymenixos, ... }:
let
  inherit (builtins) catAttrs concatStringsSep head;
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
    writes:
    let
      outcome = nine_p.implementation {
        node = {
          mount_point = "/nix/store";
          tag = "store";
        };
        settings = { inherit writes; };
      };
    in
    (head outcome.contributions).value;
  step_record = step: {
    inherit (step) name predecessors;
    arguments = catAttrs "text" step.invocation.arguments;
  };
  step_records = writes: map step_record (work writes).steps.completion;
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
    name = "a share refuses every write by default";
    outcome = setting_errors { };
    expectation = [ ];
  }
  {
    name = "a mode of writes beside refusal and memory is a mismatch";
    outcome = setting_errors { writes = "disk"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a share that refuses writes is mounted read only below the root";
    outcome = {
      modules = (work "refusal").modules.start;
      steps = step_records "refusal";
    };
    expectation = {
      modules = [
        "9p"
        "9pnet_virtio"
      ];
      steps = [
        {
          name = "mount /nix/store";
          predecessors = [ "root" ];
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
    name = "a share that takes its writes in memory is an overlay below memory";
    outcome = {
      modules = (work "memory").modules.start;
      steps = step_records "memory";
    };
    expectation = {
      modules = [
        "9p"
        "9pnet_virtio"
        "overlay"
      ];
      steps = [
        {
          name = "share /nix/store";
          predecessors = [ "root" ];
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
          name = "memory /nix/store";
          predecessors = [ "root" ];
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
          name = "layers /nix/store";
          predecessors = [ "memory /nix/store" ];
          arguments = [
            "--parents"
            "/layers/shares/store/memory/upper"
            "/layers/shares/store/memory/work"
          ];
        }
        {
          name = "mount /nix/store";
          predecessors = [
            "share /nix/store"
            "layers /nix/store"
          ];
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

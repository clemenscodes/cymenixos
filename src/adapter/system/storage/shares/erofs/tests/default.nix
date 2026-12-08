{ cymenixos, ... }:
let
  inherit (builtins) catAttrs concatStringsSep head;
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
    writes:
    let
      outcome = erofs.implementation {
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
    retry = step.retry or null;
    arguments = catAttrs "text" step.invocation.arguments;
  };
  step_records = writes: map step_record (work writes).steps.completion;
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
      modules = [ "erofs" ];
      steps = [
        {
          name = "mount /nix/store";
          predecessors = [ "root" ];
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
    name = "a share that takes its writes in memory is an overlay below memory";
    outcome = {
      modules = (work "memory").modules.start;
      steps = step_records "memory";
    };
    expectation = {
      modules = [
        "erofs"
        "overlay"
      ];
      steps = [
        {
          name = "share /nix/store";
          predecessors = [ "root" ];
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
          name = "memory /nix/store";
          predecessors = [ "root" ];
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
          name = "layers /nix/store";
          predecessors = [ "memory /nix/store" ];
          retry = null;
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

{ cymenixos }:
{
  modules,
  share_invocation,
  share_settings ? { },
}:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos) process;
  inherit (cymenixos.packages) coreutils util-linux;
  inherit (process) invocation;
  layer_handoff = cymenixos.linux.layer_handoff { inherit cymenixos; };
  mount = "${util-linux}/bin/mount";
  share_mount = tag: directory: share_invocation tag directory // share_settings;
  read_only_work = node: {
    modules.start = modules;
    phases.completion = [
      (share_mount node.tag "/mnt-root${node.mount_point}")
    ];
  };
  memory_work =
    node:
    let
      inherit (node) mount_point tag;
      layer_directory = "/layers/shares/${tag}";
      share_directory = "${layer_directory}/share";
      memory_directory = "${layer_directory}/memory";
      upper_directory = "${memory_directory}/upper";
      work_directory = "${memory_directory}/work";
      memory_invocation = invocation mount [
        "--mkdir"
        "--types"
        "tmpfs"
        "--options"
        "mode=0755"
        "tmpfs"
        memory_directory
      ];
      layer_invocation = invocation "${coreutils}/bin/mkdir" [
        "--parents"
        upper_directory
        work_directory
      ];
      overlay_options = concatStringsSep "," [
        "lowerdir=${share_directory}"
        "upperdir=${upper_directory}"
        "workdir=${work_directory}"
      ];
      overlay_invocation = invocation mount [
        "--mkdir"
        "--types"
        "overlay"
        "--options"
        overlay_options
        "overlay"
        "/mnt-root${mount_point}"
      ];
    in
    {
      modules.start = modules ++ [ "overlay" ];
      phases.completion = [
        (share_mount tag share_directory)
        memory_invocation
        layer_invocation
        overlay_invocation
        (layer_handoff share_directory)
        (layer_handoff memory_directory)
      ];
    };
in
{
  work = memory_writes: if memory_writes then memory_work else read_only_work;
}

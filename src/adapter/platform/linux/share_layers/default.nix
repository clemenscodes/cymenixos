{ cymenixos }:
{
  modules,
  share_invocation,
  share_settings ? { },
}:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos) process type;
  inherit (cymenixos.packages) coreutils util-linux;
  inherit (process) invocation step;
  mount = "${util-linux}/bin/mount";
  root_settings = {
    predecessors = [ "root" ];
  };
  share_step =
    name: tag: directory:
    step name (share_invocation tag directory) (root_settings // share_settings);
  refusal_work = node: {
    modules.start = modules;
    steps.completion = [
      (share_step "mount ${node.mount_point}" node.tag "/mnt-root${node.mount_point}")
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
      share_name = "share ${mount_point}";
      memory_name = "memory ${mount_point}";
      layer_name = "layers ${mount_point}";
      memory_invocation = invocation mount [
        "--mkdir"
        "--types"
        "tmpfs"
        "--options"
        "mode=0755"
        "tmpfs"
        memory_directory
      ];
      memory_step = step memory_name memory_invocation root_settings;
      layer_invocation = invocation "${coreutils}/bin/mkdir" [
        "--parents"
        upper_directory
        work_directory
      ];
      layer_step = step layer_name layer_invocation {
        predecessors = [ memory_name ];
      };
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
      overlay_step = step "mount ${mount_point}" overlay_invocation {
        predecessors = [
          share_name
          layer_name
        ];
      };
    in
    {
      modules.start = modules ++ [ "overlay" ];
      steps.completion = [
        (share_step share_name tag share_directory)
        memory_step
        layer_step
        overlay_step
      ];
    };
in
{
  write_modes = type.enumeration [
    "refusal"
    "memory"
  ];
  works = {
    refusal = refusal_work;
    memory = memory_work;
  };
}

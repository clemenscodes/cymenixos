{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages) coreutils util-linux;
  inherit (process) invocation step;
  mount = "${util-linux}/bin/mount";
  share_options = "trans=virtio,version=9p2000.L,ro,msize=1048576,cache=loose";
  share_invocation =
    tag: directory:
    invocation mount [
      "--mkdir"
      "--types"
      "9p"
      "--options"
      share_options
      tag
      directory
    ];
  write_modes = type.enumeration [
    "refusal"
    "memory"
  ];
  refusal_work =
    node:
    let
      directory = "/mnt-root${node.mount_point}";
      share_mount = share_invocation node.tag directory;
      share_step = step "mount ${node.mount_point}" share_mount {
        predecessors = [ "root" ];
      };
    in
    {
      modules.start = [
        "9p"
        "9pnet_virtio"
      ];
      steps.completion = [ share_step ];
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
      share_mount = share_invocation tag share_directory;
      share_step = step share_name share_mount {
        predecessors = [ "root" ];
      };
      memory_invocation = invocation mount [
        "--mkdir"
        "--types"
        "tmpfs"
        "--options"
        "mode=0755"
        "tmpfs"
        memory_directory
      ];
      memory_step = step memory_name memory_invocation {
        predecessors = [ "root" ];
      };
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
      modules.start = [
        "9p"
        "9pnet_virtio"
        "overlay"
      ];
      steps.completion = [
        share_step
        memory_step
        layer_step
        overlay_step
      ];
    };
  works = {
    refusal = refusal_work;
    memory = memory_work;
  };
in
adapter {
  port = ports.system.storage.shares;
  name = "nine_p";
  receivers = [ ports.flavors.startup.initramfs ];
  settings = structure "nine_p" {
    writes = structure.field write_modes { default = "refusal"; };
  };
  implementation =
    { node, settings, ... }:
    let
      work = works.${settings.writes} node;
    in
    {
      contributions = [ (contribution ports.flavors.startup.initramfs work) ];
    };
}

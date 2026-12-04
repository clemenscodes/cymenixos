{ cymenixos, ... }:
let
  inherit (builtins) concatStringsSep;
  inherit (cymenixos)
    contribution
    error
    packages
    ports
    process
    ;
  inherit (packages)
    busybox
    coreutils
    lib
    squashfsTools
    util-linux
    writeShellApplication
    ;
  inherit (lib) optional;
  inherit (process) invocation step;
  retry = cymenixos.storage.device_retry;
  mount = "${util-linux}/bin/mount";
  writer = writeShellApplication {
    name = "squashfs-writer";
    runtimeInputs = [ squashfsTools ];
    text = ''
      directory="$1"
      file="$2"
      mksquashfs "$directory" "$file" -noappend -comp zstd -all-root -no-progress -quiet
    '';
  };
  image_directory = "/layers/image";
  memory_directory = "/layers/memory";
  upper_directory = "${memory_directory}/upper";
  work_directory = "${memory_directory}/work";
  memory_invocation = invocation mount [
    "--mkdir"
    "--types"
    "tmpfs"
    "--options"
    "mode=0755,size=95%"
    "tmpfs"
    memory_directory
  ];
  memory_step = step "root memory" memory_invocation {
    predecessors = [ "resumption" ];
  };
  seed_directory = "/layers/seed";
  layer_invocation = invocation "${busybox}/bin/sh" [
    "-c"
    (concatStringsSep "\n" [
      "${coreutils}/bin/mkdir --parents ${upper_directory} ${work_directory}"
      "if [ -d ${seed_directory} ]; then"
      "  ${coreutils}/bin/cp --archive ${seed_directory}/. ${upper_directory}/"
      "fi"
    ])
  ];
  layer_step = step "root layers" layer_invocation {
    predecessors = [ "root memory" ];
  };
  overlay_options = concatStringsSep "," [
    "lowerdir=${image_directory}"
    "upperdir=${upper_directory}"
    "workdir=${work_directory}"
  ];
  overlay_invocation = invocation mount [
    "--types"
    "overlay"
    "--options"
    overlay_options
    "overlay"
    "/mnt-root"
  ];
  overlay_step = step "root" overlay_invocation {
    predecessors = [
      "root layers"
      "root image"
    ];
  };
  mount_point_error =
    mount_point:
    error.mismatch.type {
      path = [ "mount_point" ];
      expectation = "a squashfs that is the root or mounted nowhere";
      finding = "the mount point ${mount_point}";
    };
  implementation =
    { node, device, ... }:
    let
      inherit (node) mount_point;
      device_predecessors = optional (device.step != null) device.step;
      image_invocation = invocation mount [
        "--mkdir"
        "--types"
        "squashfs"
        "--options"
        "loop,ro"
        device.path
        image_directory
      ];
      image_step = step "root image" image_invocation {
        predecessors = [ "resumption" ] ++ device_predecessors;
        inherit retry;
      };
      root_contribution = contribution ports.flavors.startup.initramfs {
        modules.start = [
          "loop"
          "squashfs"
          "overlay"
        ];
        steps.root = [
          memory_step
          layer_step
          image_step
          overlay_step
        ];
      };
      root_presence = mount_point == "/";
      mount_presence = mount_point != null && !root_presence;
      errors = optional mount_presence (mount_point_error mount_point);
    in
    {
      interface = {
        format = "squashfs";
        device = device.path;
        inherit mount_point;
        subvolumes = { };
        writer = "${writer}/bin/squashfs-writer";
      };
      contributions = optional root_presence root_contribution;
      inherit errors;
    };
in
cymenixos.storage.file_system_adapter.partition {
  port = ports.system.storage.pools.partitions.filesystem;
  inherit (ports.system.storage) unlocking;
  inherit (ports.system) storage;
  name = "squashfs";
  declaration = {
    receivers = [ ports.flavors.startup.initramfs ];
    inherit implementation;
  };
}

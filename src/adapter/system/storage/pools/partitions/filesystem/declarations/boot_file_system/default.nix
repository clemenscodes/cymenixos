{ cymenixos }:
let
  inherit (builtins) filter;
  inherit (cymenixos.packages) efifs;
  inherit (cymenixos.packages.lib) optional;
in
{
  image_name,
  device,
  entries,
  mounts,
  mount_stage ? "start",
  identity ? null,
  early_mount ? null,
}:
let
  device_drivers = device.firmware_drivers or [ ];
  own_images = optional (image_name != null) "${efifs}/lib/efifs/${image_name}";
  firmware_drivers =
    if device_drivers == null then null else device_drivers ++ own_images;
  mount_presence = mount: mount.mount_point != null;
  stated_mounts = filter mount_presence mounts;
  file_system = mount: {
    inherit (mount) mount_point root;
    inherit
      firmware_drivers
      mount_stage
      entries
      identity
      early_mount
      ;
    boot_device = device.boot_device or null;
    layers = device.layers or [ ];
  };
in
optional (stated_mounts != [ ]) {
  file_systems = map file_system stated_mounts;
}

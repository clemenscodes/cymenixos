{ cymenixos, ... }:
let
  inherit (builtins) head match;
  port_key =
    "system.storage.pools.(pool).partitions.(partition)"
    + ".subpool.volumes.(volume).filesystem";
  vfat = import ../. { inherit cymenixos; };
  path_step = entry: name: { inherit entry name; };
  outcome =
    growth:
    vfat.implementation {
      node = {
        mount_point = "/boot";
        options = [ ];
        owner = null;
      };
      settings.volume_identifier = null;
      entries = {
        pool = "system";
        partition = "disk";
        volume = "files";
      };
      entry_path = [
        (path_step "pool" "system")
        (path_step "partition" "disk")
        (path_step "volume" "files")
      ];
      dependencies = {
        subpool = {
          devices.files = {
            path = "/dev/mapper/system-files";
            step = "subpool system.disk";
          };
          volume_kind = "block_device";
          installation.volumes.files.growth = "/lvm-volume-extension";
        };
        volumes.entries.files = {
          encryption = "plaintext";
          inherit growth;
        };
        unlocking = null;
        storage.root = {
          pool = "system";
          partition = "disk";
          volume = "root";
        };
      };
    };
  plain = outcome null;
  grown = outcome {
    reserve = "1G";
    step = "1G";
    limit = null;
  };
  growth_text = plain.interface.installation.growth;
in
[
  {
    name = "a vfat belongs to the file system of a volume";
    outcome = {
      port = vfat.port.key;
      inherit (vfat) name;
    };
    expectation = {
      port = port_key;
      name = "vfat";
    };
  }
  {
    name = "a volume is formatted vfat on the device its subpool states for it";
    outcome = plain.interface.device;
    expectation = "/dev/mapper/system-files";
  }
  {
    name = "the growth of a vfat names a program of its own";
    outcome = match ".*/bin/vfat-growth" growth_text != null;
    expectation = true;
  }
  {
    name = "a vfat on a volume with a rule of growth grows it through the bootloader";
    outcome =
      let
        bootloader_contributions = builtins.filter (
          contribution: contribution.receiver.key == "system.startup.bootloader"
        ) grown.contributions;
        growths = builtins.concatMap (
          contribution: contribution.value.growths or [ ]
        ) bootloader_contributions;
      in
      match ".*/bin/volume-growth-system-disk-files" (head growths) != null;
    expectation = true;
  }
]

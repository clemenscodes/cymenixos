{ cymenixos, ... }:
let
  inherit (builtins) head match;
  zfs = import ../. {
    cymenixos = cymenixos // {
      packages = cymenixos.packages // {
        writeShellApplication = program: "/${program.name}\n${program.text}";
      };
    };
  };
  settings =
    value:
    cymenixos.filling {
      type = zfs.settings;
      inherit value;
    };
  plain_device = {
    path = "PARTUUID=5f39a1fb";
    firmware_drivers = [ ];
  };
  path_segment = entry: name: { inherit entry name; };
  outcome =
    {
      encryption ? false,
      setting_values ? { },
      container_device ? plain_device,
    }:
    zfs.implementation {
      node.name = "system";
      settings = settings setting_values;
      entries = {
        pool = "system";
        partition = "vault";
      };
      entry_path = [
        (path_segment "pool" "system")
        (path_segment "partition" "vault")
      ];
      dependencies = {
        pool.devices.vault = container_device;
        partitions.entries.vault = { inherit encryption; };
        volumes.entries.boot = {
          size = null;
          growth = null;
          encryption = false;
        };
        enclosing = null;
      };
    };
  plain = outcome { };
  grub = outcome { setting_values.compatibility = "grub"; };
  grub_creation = grub.interface.installation.creation;
  plain_creation = plain.interface.installation.creation;
  property_creation =
    (outcome {
      setting_values.properties = {
        pool.ashift = "12";
        file_system = {
          compression = "zstd";
          xattr = "sa";
        };
      };
    }).interface.installation.creation;
  root_value = result: head result.interface.realization.root;
  presence = pattern: text: match pattern text != null;
in
[
  {
    name = "a zfs offers the channels drivers, root, early, unlocking and probes of linux";
    outcome = {
      inherit (zfs) realizations kernel_interfaces;
      inherit (zfs) required_realizations;
    };
    expectation = {
      realizations = [
        "drivers"
        "root"
        "early"
        "unlocking"
        "probes"
      ];
      kernel_interfaces = [ "linux" ];
      required_realizations = [
        "root"
        "unlocking"
      ];
    };
  }
  {
    name =
      "a dataset of a pool on a plaintext partition is seen by the firmware through the drivers "
      + "of that partition, none";
    outcome = plain.interface.devices.boot.firmware_drivers;
    expectation = [ ];
  }
  {
    name =
      "a dataset of a pool on a volume of LVM retains the name GRUB gives that volume, so GRUB"
      + " searches its menu there first";
    outcome = {
      volume =
        (outcome {
          container_device = plain_device // {
            boot_device = "lvm/system-files";
          };
        }).interface.devices.boot.boot_device;
      partition = plain.interface.devices.boot.boot_device;
    };
    expectation = {
      volume = "lvm/system-files";
      partition = null;
    };
  }
  {
    name = "a pool of ZFS states its name as the label GRUB reads on every member";
    outcome = plain.interface.label;
    expectation = "system";
  }
  {
    name = "a dataset of a pool on a ciphertext partition is seen by no firmware";
    outcome =
      (outcome { encryption = true; }).interface.devices.boot.firmware_drivers;
    expectation = null;
  }
  {
    name =
      "a pool of the compatibility grub is created with the features the readers of GRUB read, "
      + "whose file every machine of the pool retains";
    outcome = {
      inherit (grub.interface) compatibility;
      creation = presence ".*zpool create .*-o compatibility=grub .*" grub_creation;
      file = presence ".*install -D --mode=0644 .*/etc/zfs/compatibility.d/grub.*" grub_creation;
      configuration = map (file: file.path) (root_value grub).configuration_files;
    };
    expectation = {
      compatibility = "grub";
      creation = true;
      file = true;
      configuration = [ "/etc/zfs/compatibility.d/grub" ];
    };
  }
  {
    name = "a pool without properties is created with the properties ZFS chooses itself";
    outcome = {
      pool = presence ".*ashift.*" plain_creation;
      file_system = presence ".*(compression|acltype|xattr|atime).*" plain_creation;
      mount = presence ".*-O mountpoint=none -O canmount=off .*" plain_creation;
    };
    expectation = {
      pool = false;
      file_system = false;
      mount = true;
    };
  }
  {
    name = "the properties a machine declares reach the creation of its pool";
    outcome = {
      pool = presence ".*zpool create .*-o 'ashift=12' .*" property_creation;
      file_system = presence ".*-O 'compression=zstd' -O 'xattr=sa' .*" property_creation;
    };
    expectation = {
      pool = true;
      file_system = true;
    };
  }
  {
    name = "a pool without a compatibility names none and retains no file of features";
    outcome = {
      inherit (plain.interface) compatibility;
      creation = presence ".*compatibility.*" plain.interface.installation.creation;
      configuration = (root_value plain).configuration_files;
    };
    expectation = {
      compatibility = null;
      creation = false;
      configuration = [ ];
    };
  }
  {
    name =
      "the probe imports a pool only from the devices it receives "
      + "and refuses one whose devices differ from them";
    outcome =
      let
        inherit (plain.interface.installation) probe;
        presence = pattern: match pattern probe != null;
      in
      {
        search = presence (
          ".*search_arguments[+]=[(]-d \"[$]device\"[)].*"
          + "zpool import -N -f \"[$][{]search_arguments[[]@[]][}]\" \"[$]pool_name\".*"
        );
        listing = presence ".*zpool list -v -H -P -L -o name \"[$]pool_name\".*";
        comparison = presence (
          ".*if [[] \"[$]stated_text\" != \"[$]pool_text\" []]; then\n"
          + "[^\n]*\n"
          + " *if [[] \"[$]probe_import\" -eq 1 []]; then\n"
          + " *zpool export \"[$]pool_name\"\n"
          + " *fi\n"
          + " *exit 5\n.*"
        );
      };
    expectation = {
      search = true;
      listing = true;
      comparison = true;
    };
  }
  {
    name =
      "every dataset names the layers below its device and the import of its pool from that"
      + " device in an image without the store, whose kernel builds ZFS in";
    outcome =
      let
        layers =
          (outcome {
            container_device = plain_device // {
              layers = [ { opening = "below"; } ];
            };
          }).interface.devices.boot.layers;
        layer = builtins.elemAt layers 1;
      in
      {
        lower_opening = (head layers).opening;
        inherit (layer) opening closing;
        programs = map baseNameOf layer.programs;
        inherit (layer.kernel) options;
        integration =
          match ".*copy-builtin \"[$]kernel_tree\".*" (head layer.kernel.integrations)
          != null;
      };
    expectation = {
      lower_opening = "below";
      opening = "zpool import -N -f -d 'PARTUUID=5f39a1fb' system\n";
      closing = "zpool export system\n";
      programs = [
        "zpool"
        "zfs"
      ];
      options = [
        "CRYPTO_DEFLATE"
        "EFI_PARTITION"
        "PARTITION_ADVANCED"
        "ZFS"
      ];
      integration = true;
    };
  }
  {
    name = "the import of a pool is the assembly at the location of its partition, retried";
    outcome =
      let
        work = head (head plain.interface.realization.early).phases.block_device;
        invocation = head work.invocations;
      in
      {
        inherit (work) location stage;
        inherit (invocation) retry;
        arguments = map (argument: argument.text) invocation.arguments;
      };
    expectation = {
      location = [
        "system"
        "vault"
      ];
      stage = "assembly";
      retry = cymenixos.storage.device_retry;
      arguments = [
        "import"
        "-N"
        "-f"
        "system"
      ];
    };
  }
  {
    name =
      "the closing waits a bounded time for a pool that a program which just ended "
      + "still retains open, and names the pool that stays busy";
    outcome =
      let
        inherit (plain.interface.installation) closing;
        presence = pattern: match pattern closing != null;
      in
      {
        retry = presence ".*until export_error=[$][(]zpool export \"[$]pool_name\" 2>&1[)]; do\n.*";
        bound = presence ".*-ge 20 .*zfs-closing: [$]pool_name stays busy.*";
      };
    expectation = {
      retry = true;
      bound = true;
    };
  }
]

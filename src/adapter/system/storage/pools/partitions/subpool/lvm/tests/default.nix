{ cymenixos, ... }:
let
  inherit (builtins)
    head
    length
    match
    ;
  port_key = "system.storage.pools.(pool).partitions.(partition).subpool";
  ports = {
    system.storage = {
      pools.partitions.subpool = {
        key = port_key;
        dependencies = { };
      };
      unlocking.key = "system.storage.unlocking";
    };
  };
  volume_driver_image = "/volume-driver/lib/volume-driver/volume_driver_x64.efi";
  lvm2 = {
    bin = "/lvm2-bin";
    scripts = "/lvm2-scripts";
  };
  lvm = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lvm2;
        device_mapper_rules = "/device-mapper-rules";
        volume_driver = "/volume-driver";
        writeText = name: _: "/${name}";
        coreutils = "/coreutils";
        e2fsprogs = "/e2fsprogs";
        btrfs-progs = "/btrfs-progs";
        util-linux = "/util-linux";
        gnugrep = "/gnugrep";
        gzip = "/gzip";
        lib = {
          escapeShellArg = text: "'${text}'";
          concatStrings = builtins.concatStringsSep "";
          hasSuffix =
            suffix: text:
            let
              text_length = builtins.stringLength text;
              suffix_length = builtins.stringLength suffix;
            in
            text_length >= suffix_length
            &&
              builtins.substring (text_length - suffix_length) suffix_length text == suffix;
        };
        writeShellApplication = program: "/${program.name}\n${program.text}";
        callPackage = _: _: { lvm = "/early/bin/lvm"; };
      };
    };
  };
  identifier =
    cymenixos.tree.families."system/storage/pools/disk_identifiers".partition
      {
        serial = "S6B0NL0W000001";
        pool = "system";
        partition = "vault";
      };
  plain_device = {
    path = "PARTUUID=${identifier}";
    firmware_drivers = [ ];
  };
  volume_setting = size: encryption: {
    inherit size encryption;
    growth = null;
  };
  path_segment = entry: name: { inherit entry name; };
  outcome =
    {
      name ? "vault",
      encryption ? false,
      containers ? [ ],
      setting_values ? { },
      volumes ? {
        root = volume_setting "8G" false;
        home = volume_setting null false;
      },
    }:
    lvm.implementation {
      node = { inherit name; };
      settings = cymenixos.filling {
        type = lvm.settings;
        value = setting_values;
      };
      entries = {
        pool = "system";
        partition = "vault";
      };
      entry_path = [
        (path_segment "pool" "system")
        (path_segment "partition" "vault")
      ]
      ++ map (path_segment "volume") containers;
      dependencies = {
        pool.devices.vault = plain_device;
        partitions.entries.vault = { inherit encryption; };
        volumes.entries = volumes;
      };
    };
  invocation_record = invocation: {
    inherit (invocation) program;
    arguments = map (argument: argument.text) invocation.arguments;
  };
  work_record = work: {
    inherit (work) location stage;
    invocations = map invocation_record work.invocations;
  };
  plain = outcome { };
  device_record = device: removeAttrs device [ "layers" ];
  wide = outcome { setting_values.extent.size.mebibytes = 8; };
  creation_presence =
    pattern: result: match pattern result.interface.installation.creation != null;
  channel_value = channel: head plain.interface.realization.${channel};
  block_device_works =
    result: (head result.interface.realization.early).phases.block_device;
  activation_work = result: head (block_device_works result);
  work_location = work: { inherit (work) location stage; };
in
[
  {
    name = "a lvm belongs to the subpool and offers five channels of linux";
    outcome = {
      port = lvm.port.key;
      inherit (lvm) name realizations kernel_interfaces;
      inherit (lvm) required_realizations;
    };
    expectation = {
      port = port_key;
      name = "lvm";
      realizations = [
        "devices"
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
    name = "the writer of a subpool names its group and retains a megabyte and an extent";
    outcome = {
      group =
        match "/lvm-writer\ngroup_name=.vault.\n.*" plain.interface.writer.program
        != null;
      inherit (plain.interface.writer) overhead;
    };
    expectation = {
      group = true;
      overhead = 5242880;
    };
  }
  {
    name = "a group takes the extents of LVM itself, 4 MiB, in its writer and its creation";
    outcome = {
      writer =
        match ".*\nextent_bytes=4194304\n.*" plain.interface.writer.program != null;
      creation = creation_presence ".*--physicalextentsize 4m .*" plain;
    };
    expectation = {
      writer = true;
      creation = true;
    };
  }
  {
    name = "the extent a machine declares reaches the writer, its overhead and the creation";
    outcome = {
      writer =
        match ".*\nextent_bytes=8388608\n.*" wide.interface.writer.program != null;
      inherit (wide.interface.writer) overhead;
      creation = creation_presence ".*--physicalextentsize 8m .*" wide;
    };
    expectation = {
      writer = true;
      overhead = 9437184;
      creation = true;
    };
  }
  {
    name =
      "every volume of a subpool is a device below /dev/mapper, "
      + "which the firmware sees through the volume driver";
    outcome = builtins.mapAttrs (_: device_record) plain.interface.devices;
    expectation = {
      root = {
        path = "/dev/mapper/vault-root";
        boot_device = "lvm/vault-root";
        firmware_drivers = [ volume_driver_image ];
      };
      home = {
        path = "/dev/mapper/vault-home";
        boot_device = "lvm/vault-home";
        firmware_drivers = [ volume_driver_image ];
      };
    };
  }
  {
    name = "a dash in the names of a subpool and a volume doubles in the path";
    outcome = (outcome { name = "big-vault"; }).interface.devices.root.path;
    expectation = "/dev/mapper/big--vault-root";
  }
  {
    name = "the activation of a subpool is the assembly at the location of its partition";
    outcome = work_record (activation_work plain);
    expectation = {
      location = [
        "system"
        "vault"
      ];
      stage = "assembly";
      invocations = [
        {
          program = "/lvm2-bin/bin/lvm";
          arguments = [
            "vgchange"
            "--activate"
            "y"
            "--sysinit"
            "--config"
            "activation { udev_sync = 0 udev_rules = 0 }"
            "vault"
          ];
        }
      ];
    };
  }
  {
    name = "a subpool below a volume is the assembly at the location of that volume";
    outcome = work_location (
      activation_work (outcome {
        containers = [ "outer" ];
      })
    );
    expectation = {
      location = [
        "system"
        "vault"
        "outer"
      ];
      stage = "assembly";
    };
  }
  {
    name =
      "every volume is the presence of its device at its location, "
      + "which the opening of a ciphertext volume follows";
    outcome = map work_record (
      builtins.tail (
        block_device_works (outcome {
          volumes = {
            root = volume_setting "8G" true;
            home = volume_setting null false;
          };
        })
      )
    );
    expectation = [
      {
        location = [
          "system"
          "vault"
          "home"
        ];
        stage = "presence";
        invocations = [
          {
            program = "/coreutils/bin/test";
            arguments = [
              "-e"
              "/dev/mapper/vault-home"
            ];
          }
        ];
      }
      {
        location = [
          "system"
          "vault"
          "root"
        ];
        stage = "presence";
        invocations = [
          {
            program = "/coreutils/bin/test";
            arguments = [
              "-e"
              "/dev/mapper/vault-root"
            ];
          }
        ];
      }
    ];
  }
  {
    name = "a ciphertext volume reaches the unlocking by its location and its device";
    outcome =
      let
        result = outcome {
          volumes = {
            root = volume_setting "8G" true;
            home = volume_setting null false;
          };
        };
        unlocking_value = head result.interface.realization.unlocking;
      in
      {
        locations = map (
          location:
          location
          // {
            copies = map (copy: { device = device_record copy.device; }) location.copies;
          }
        ) unlocking_value.locations;
      };
    expectation = {
      locations = [
        {
          location = [
            "system"
            "vault"
            "root"
          ];
          copies = [
            {
              device = {
                path = "/dev/mapper/vault-root";
                boot_device = "lvm/vault-root";
                firmware_drivers = [ volume_driver_image ];
              };
            }
          ];
        }
      ];
    };
  }
  {
    name = "every volume of a subpool grows by extension within its group";
    outcome =
      match ".*/bin/lvm-volume-extension" plain.interface.installation.volumes.root.growth
      != null;
    expectation = true;
  }
  {
    name = "the devices receive the rules of the logical volume manager";
    outcome = length plain.interface.realization.devices;
    expectation = 1;
  }
  {
    name = "the rules of the devices are those of the device mapper";
    outcome = channel_value "devices";
    expectation.rules.derivations = [ "/device-mapper-rules" ];
  }
  {
    name = "the root provides lvm2 and its configuration at /etc/lvm";
    outcome = channel_value "root";
    expectation = {
      programs = [ lvm2 ];
      configuration_files = [
        {
          path = "/etc/lvm/lvm.conf";
          source = "/lvm.conf";
        }
      ];
    };
  }
  {
    name = "the initramfs loads the modules of the device mapper";
    outcome = (channel_value "early").modules.start;
    expectation = [
      "dm_mod"
      "dm_snapshot"
    ];
  }
  {
    name = "two volumes without a size are a mismatch at the size of the second";
    outcome =
      let
        result = outcome {
          volumes = {
            root = volume_setting null false;
            home = volume_setting null false;
          };
        };
        error_record = entry: {
          inherit (entry) variant path;
        };
      in
      map error_record result.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "volumes"
          "root"
          "size"
        ];
      }
    ];
  }
  {
    name = "the creation of a subpool creates every sized volume before the rest of the group";
    outcome =
      match (
        ".*--name 'root' --size '8G' \"[$]group_name\".*"
        + "--name 'home' --extents 100%FREE \"[$]group_name\".*"
      ) plain.interface.installation.creation != null;
    expectation = true;
  }
  {
    name = "a volume with a share takes that share of the whole group";
    outcome =
      match ".*--name 'vault' --extents '80%VG' \"[$]group_name\".*"
        (outcome {
          volumes = {
            vault = volume_setting "80%" false;
            files = volume_setting "4G" false;
          };
        }).interface.installation.creation != null;
    expectation = true;
  }
  {
    name = "the probe of a subpool asks for its group and every volume";
    outcome =
      let
        probe_pattern = ".*group_name='vault'.*stated_volume_names=[(]'home' 'root'[)].*";
      in
      match probe_pattern plain.interface.installation.probe != null;
    expectation = true;
  }
  {
    name = "the activation of a subpool is retried while its devices have not appeared yet";
    outcome = (head (activation_work plain).invocations).retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "a volume without a size beside a volume that grows is a mismatch at its size";
    outcome =
      let
        result = outcome {
          volumes = {
            files = volume_setting "4G" false // {
              growth = {
                reserve = "1G";
                increment = "1G";
                limit = null;
              };
            };
            vault = volume_setting null false;
          };
        };
        error_record = entry: {
          inherit (entry) variant path;
        };
      in
      map error_record result.errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [
          "volumes"
          "vault"
          "size"
        ];
      }
    ];
  }
  {
    name = "a volume without a size that grows alone in its group conforms";
    outcome =
      (outcome {
        volumes = {
          vault = volume_setting null false // {
            growth = {
              reserve = "1G";
              increment = "1G";
              limit = null;
            };
          };
          files = volume_setting "4G" false;
        };
      }).errors or [ ];
    expectation = [ ];
  }
  {
    name = "the creation of a subpool adds every device outside the group to it";
    outcome =
      match (
        ".*vgcreate .*for device in \"[$]@\"; do\n"
        + " *owner=[$][(]lvm_listing pvs vg_name \"[$]device\"[)]\n"
        + " *if [[] -z \"[$]owner\" []]; then\n"
        + " *lvm vgextend [^\n]* \"[$]group_name\" \"[$]device\"\n.*"
      ) plain.interface.installation.creation != null;
    expectation = true;
  }
  {
    name = "the probe of a subpool finds a member outside the group incomplete";
    outcome =
      match (
        ".*if [[] -z \"[$]owner\" []]; then\n"
        + " *echo \"lvm-probe: [$]device belongs to no group\"\n"
        + " *probe_status=6\n.*"
      ) plain.interface.installation.probe != null;
    expectation = true;
  }
  {
    name =
      "every volume of a subpool names the layer that activates its group in an image without"
      + " the store, after the layers of the device below it";
    outcome =
      let
        layer = head plain.interface.devices.root.layers;
      in
      {
        count = builtins.length plain.interface.devices.root.layers;
        activation = match ".*--activate y.*'vault'.*vgmknodes.*" layer.opening != null;
        deactivation = match ".*--activate n.*'vault'.*" layer.closing != null;
        inherit (layer) programs kernel;
      };
    expectation = {
      count = 1;
      activation = true;
      deactivation = true;
      programs = [ "/early/bin/lvm" ];
      kernel.options = [
        "MD"
        "BLK_DEV_DM"
      ];
    };
  }
]

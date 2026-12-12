{ cymenixos, ... }:
let
  inherit (builtins) elemAt head match;
  port_key = "system.storage.pools.(pool).partitions.(partition).subpool";
  ports = {
    system.storage = {
      pools.partitions.subpool = {
        key = port_key;
        dependencies = { };
      };
      unlocking.key = "system.storage.unlocking";
    };
    system.startup.bootloader.key = "system.startup.bootloader";
    flavors = {
      startup.initramfs.key = "flavors.(flavor).startup.initramfs";
      startup.init.key = "flavors.(flavor).startup.init";
      hardware.devices.key = "flavors.(flavor).hardware.devices";
      base.hierarchy.key = "flavors.(flavor).base.hierarchy";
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
      };
    };
  };
  identifier = cymenixos.storage.identifiers.partition {
    serial = "S6B0NL0W000001";
    pool = "system";
    partition = "vault";
  };
  plain_device = {
    path = "PARTUUID=${identifier}";
    step = null;
    firmware_drivers = [ ];
  };
  volume_setting = size: encryption: {
    inherit size encryption;
    growth = null;
  };
  path_step = entry: name: { inherit entry name; };
  outcome =
    {
      name ? "vault",
      encryption ? "plaintext",
      containers ? [ ],
      setting_values ? { },
      volumes ? {
        root = volume_setting "8G" "plaintext";
        home = volume_setting null "plaintext";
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
        (path_step "pool" "system")
        (path_step "partition" "vault")
      ]
      ++ map (path_step "volume") containers;
      dependencies = {
        pool.devices.vault = plain_device;
        partitions.entries.vault = { inherit encryption; };
        volumes.entries = volumes;
      };
    };
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  plain = outcome { };
  wide = outcome { setting_values.extent.size.mebibytes = 8; };
  creation_presence =
    pattern: result: match pattern result.interface.installation.creation != null;
  contribution_value = index: (elemAt plain.contributions index).value;
  block_device_steps =
    result: (elemAt result.contributions 2).value.steps.block_device;
  activation_steps = result: [ (head (block_device_steps result)) ];
  step_order = step: { inherit (step) name predecessors; };
in
[
  {
    name = "a lvm belongs to the subpool and reaches its four receivers";
    outcome = {
      port = lvm.port.key;
      inherit (lvm) name;
      receivers = map (receiver: receiver.key) lvm.receivers;
    };
    expectation = {
      port = port_key;
      name = "lvm";
      receivers = [
        "flavors.(flavor).startup.initramfs"
        "flavors.(flavor).hardware.devices"
        "flavors.(flavor).base.hierarchy"
        "system.storage.unlocking"
      ];
    };
  }
  {
    name = "the writer of a subpool names its group and keeps a megabyte and an extent";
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
    outcome = plain.interface.devices;
    expectation = {
      root = {
        path = "/dev/mapper/vault-root";
        boot_device = "lvm/vault-root";
        step = "subpool system.vault";
        firmware_drivers = [ volume_driver_image ];
      };
      home = {
        path = "/dev/mapper/vault-home";
        boot_device = "lvm/vault-home";
        step = "subpool system.vault";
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
    name = "the activation of a plaintext subpool waits for the device settlement";
    outcome = map step_record (activation_steps plain);
    expectation = [
      {
        name = "subpool system.vault";
        predecessors = [
          "modules"
          "device_preparation"
        ];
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
  }
  {
    name = "a subpool on an encrypted partition waits for the step that opens it";
    outcome =
      let
        result = outcome { encryption = "ciphertext"; };
      in
      map (step: step.predecessors) (activation_steps result);
    expectation = [
      [
        "modules"
        "unlocking system-vault"
      ]
    ];
  }
  {
    name = "a subpool below a volume waits for the step of that volume";
    outcome = map (step: step.predecessors) (
      activation_steps (outcome {
        containers = [ "outer" ];
      })
    );
    expectation = [
      [
        "modules"
        "volume system.vault.outer"
      ]
    ];
  }
  {
    name = "every volume has a step after which its device exists, opened where it is ciphertext";
    outcome = map step_order (
      builtins.tail (
        block_device_steps (outcome {
          volumes = {
            root = volume_setting "8G" "ciphertext";
            home = volume_setting null "plaintext";
          };
        })
      )
    );
    expectation = [
      {
        name = "volume system.vault.home";
        predecessors = [ "subpool system.vault" ];
      }
      {
        name = "volume system.vault.root";
        predecessors = [ "unlocking system-vault-root" ];
      }
    ];
  }
  {
    name = "a ciphertext volume reaches the unlocking by its place and its device";
    outcome =
      let
        result = outcome {
          volumes = {
            root = volume_setting "8G" "ciphertext";
            home = volume_setting null "plaintext";
          };
        };
        unlocking_contribution = elemAt result.contributions 3;
      in
      {
        receiver = unlocking_contribution.receiver.key;
        inherit (unlocking_contribution) value;
      };
    expectation = {
      receiver = "system.storage.unlocking";
      value.places = [
        {
          place = [
            "system"
            "vault"
            "root"
          ];
          copies = [
            {
              device = {
                path = "/dev/mapper/vault-root";
                boot_device = "lvm/vault-root";
                step = "subpool system.vault";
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
    outcome = (head plain.contributions).receiver.key;
    expectation = "flavors.(flavor).hardware.devices";
  }
  {
    name = "the rules of the devices are those of the device mapper";
    outcome = (head plain.contributions).value;
    expectation.rules.derivations = [ "/device-mapper-rules" ];
  }
  {
    name = "the hierarchy provides lvm2 and its configuration at /etc/lvm";
    outcome = contribution_value 1;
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
    outcome = (contribution_value 2).modules.start;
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
            root = volume_setting null "plaintext";
            home = volume_setting null "plaintext";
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
            vault = volume_setting "80%" "plaintext";
            files = volume_setting "4G" "plaintext";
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
    outcome = (head (activation_steps plain)).retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "a volume without a size beside a volume that grows is a mismatch at its size";
    outcome =
      let
        result = outcome {
          volumes = {
            files = volume_setting "4G" "plaintext" // {
              growth = {
                reserve = "1G";
                step = "1G";
                limit = null;
              };
            };
            vault = volume_setting null "plaintext";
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
          vault = volume_setting null "plaintext" // {
            growth = {
              reserve = "1G";
              step = "1G";
              limit = null;
            };
          };
          files = volume_setting "4G" "plaintext";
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
]

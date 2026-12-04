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
  };
  opened_device = {
    path = "/dev/mapper/system-vault";
    step = "unlocking system-vault";
  };
  outcome =
    {
      name ? "vault",
      encryption ? "plaintext",
      unlocking ? null,
      volumes ? {
        root.size = "8G";
        home = { };
      },
    }:
    lvm.implementation {
      node = { inherit name; };
      entries = {
        pool = "system";
        partition = "vault";
      };
      dependencies = {
        pool.devices.vault = plain_device;
        pool.partitions = [
          {
            name = "vault";
            inherit identifier;
          }
        ];
        partitions.entries.vault = { inherit encryption; };
        volumes.entries = volumes;
        inherit unlocking;
      };
    };
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  plain = outcome { };
  contribution_value = index: (elemAt plain.contributions index).value;
  activation_steps =
    result: (elemAt result.contributions 2).value.steps.block_device;
in
[
  {
    name = "a lvm belongs to the subpool and reaches its five receivers";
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
        "system.startup.bootloader"
        "flavors.(flavor).startup.init"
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
    name = "every volume of a subpool is a device below /dev/mapper";
    outcome = plain.interface.devices;
    expectation = {
      root = {
        path = "/dev/mapper/vault-root";
        step = "subpool vault";
      };
      home = {
        path = "/dev/mapper/vault-home";
        step = "subpool vault";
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
        name = "subpool vault";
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
        result = outcome {
          encryption = "ciphertext";
          unlocking.devices.${identifier} = opened_device;
        };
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
    name = "an encrypted subpool without an unlocking is a dependency absence";
    outcome =
      let
        result = outcome { encryption = "ciphertext"; };
      in
      map (entry: entry.variant) result.errors;
    expectation = [ "dependency_absence" ];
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
            root = { };
            home = { };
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
    name = "the probe of a subpool asks for its group and every volume";
    outcome =
      let
        probe_pattern = ".*group_name='vault'.*stated_volume_names=[(]'home' 'root'[)].*";
      in
      match probe_pattern plain.interface.installation.probe != null;
    expectation = true;
  }
]

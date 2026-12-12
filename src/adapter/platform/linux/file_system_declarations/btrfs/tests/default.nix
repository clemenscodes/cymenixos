{ cymenixos }:
let
  inherit (builtins)
    elemAt
    filter
    head
    match
    removeAttrs
    ;
  inherit (cymenixos) filling type;
  ports = {
    flavors = {
      startup.initramfs.key = "flavors.(flavor).startup.initramfs";
      base.hierarchy.key = "flavors.(flavor).base.hierarchy";
    };
    system.startup.bootloader.key = "system.startup.bootloader";
  };
  lib = {
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
    concatStrings = builtins.concatStringsSep "";
    optionalString = condition: text: if condition then text else "";
  };
  declaration = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = {
        inherit lib;
        btrfs-progs = "/btrfs-progs";
        coreutils = "/coreutils";
        writeShellApplication = application: { outPath = application.text; };
        util-linux = "/util-linux";
      };
    };
  };
  errors =
    value:
    map (entry: entry.variant) (
      type.errors {
        type = declaration.settings;
        inherit value;
      }
    );
  device = {
    path = "PARTUUID=5f39a1fb";
    step = null;
    firmware_drivers = null;
  };
  outcome =
    {
      mount_point ? null,
      options ? [ ],
      subvolumes ? { },
      uuid ? null,
    }:
    declaration.implementation {
      node = {
        inherit mount_point options;
        owner = null;
      };
      settings = filling {
        type = declaration.settings;
        value = { inherit subvolumes uuid; };
      };
      inherit device;
      entries.partition = "system";
      entry_path = [ ];
    };
  initramfs_work = result: (elemAt result.contributions 1).value;
  root_steps = arguments: (initramfs_work (outcome arguments)).steps.root;
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  step_names = arguments: map (step: step.name) (root_steps arguments);
  home = {
    mount_point = "/home";
    options = [ "noatime" ];
  };
  renewed = {
    mount_point = "/";
    lifetime = "start";
  };
  root_subvolume_writer =
    (outcome {
      mount_point = "/";
      subvolumes = {
        root = renewed;
        logs.mount_point = "/var/log";
      };
    }).interface.writer;
  home_interface =
    (outcome {
      mount_point = "/";
      subvolumes = {
        inherit home;
        logs.mount_point = "/var/log";
      };
    }).interface;
  identified_uuid = "3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
  identified = outcome {
    mount_point = "/boot";
    uuid = identified_uuid;
  };
  identified_installation = identified.interface.installation;
  presence = pattern: text: match pattern text != null;
  creation_pattern =
    ".*mkfs.btrfs --quiet --label \"system\" --uuid ${identified_uuid}"
    + " \"[$]device\".*";
  bootloader_presence =
    contribution: contribution.receiver.key == "system.startup.bootloader";
  bootloader_identity =
    result:
    (head (head (filter bootloader_presence result.contributions))
      .value.file_systems).identity;
in
[
  {
    name =
      "a btrfs hands the bootloader its mounts as mounts of the initramfs, "
      + "so nothing of the start waits for them";
    outcome =
      map (file_system: file_system.mount_plan)
        (head (filter bootloader_presence identified.contributions)).value.file_systems;
    expectation = [ "initramfs" ];
  }
  {
    name =
      "a btrfs of a declared UUID is created, written and converted with it, migrated to it"
      + " where it has another, and found by it";
    outcome = {
      creation = presence creation_pattern identified_installation.creation;
      writer = presence ".*mkfs.btrfs --quiet --uuid ${identified_uuid} .*" (
        toString identified.interface.writer
      );
      probe = presence ".*signature-probe \"[$]device\" btrfs ${identified_uuid}; then.*" (
        toString identified_installation.probe
      );
      migration = presence (
        ".*btrfstune -f -U ${identified_uuid} \"[$]device\".*"
        + "btrfs-convert --label \"system\" --uuid ${identified_uuid} .*"
      ) identified_installation.migration;
      identity = bootloader_identity identified;
    };
    expectation = {
      creation = true;
      writer = true;
      probe = true;
      migration = true;
      identity = {
        kind = "uuid";
        value = identified_uuid;
      };
    };
  }
  {
    name = "a btrfs without a UUID converts without retagging and declares no identity";
    outcome = {
      migration =
        presence ".*btrfstune.*"
          (outcome { mount_point = "/boot"; }).interface.installation.migration;
      identity = bootloader_identity (outcome {
        mount_point = "/boot";
      });
    };
    expectation = {
      migration = false;
      identity = null;
    };
  }
  {
    name = "a UUID of the wrong form is an error at its setting";
    outcome =
      map cymenixos.error.description
        (outcome {
          mount_point = "/boot";
          uuid = "3F8E1C2A";
        }).errors;
    expectation = [
      (
        "adapters.btrfs.uuid: expected a UUID in lowercase, such as"
        + " 3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b, found 3F8E1C2A"
      )
    ];
  }
  {
    name = "the declaration of btrfs reaches the initramfs, the hierarchy and the bootloader";
    outcome = map (receiver: receiver.key) declaration.receivers;
    expectation = [
      "flavors.(flavor).startup.initramfs"
      "flavors.(flavor).base.hierarchy"
      "system.startup.bootloader"
    ];
  }
  {
    name = "a btrfs has no subvolume and no UUID unless it states them";
    outcome = filling {
      type = declaration.settings;
      value = { };
    };
    expectation = {
      subvolumes = { };
      uuid = null;
    };
  }
  {
    name = "a subvolume keeps its options empty and lives for the installation";
    outcome =
      (filling {
        type = declaration.settings;
        value.subvolumes.home.mount_point = "/home";
      }).subvolumes.home;
    expectation = {
      mount_point = "/home";
      options = [ ];
      lifetime = "installation";
    };
  }
  {
    name = "a subvolume that lives from the start conforms";
    outcome = errors { subvolumes.root = renewed; };
    expectation = [ ];
  }
  {
    name = "a lifetime beside installation and start is a type mismatch";
    outcome = errors {
      subvolumes.root = renewed // {
        lifetime = "forever";
      };
    };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "a subvolume without its mount point misses a field";
    outcome = errors { subvolumes.root.options = [ "noatime" ]; };
    expectation = [ "field_absence" ];
  }
  {
    name = "a setting beside the subvolumes is unknown";
    outcome = errors { quota = true; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the interface of a btrfs maps its subvolumes to their mount points";
    outcome = removeAttrs home_interface [
      "writer"
      "installation"
    ];
    expectation = {
      format = "btrfs";
      device = "PARTUUID=5f39a1fb";
      mount_point = "/";
      mount_plan = "initramfs";
      subvolumes = {
        home.mount_point = "/home";
        logs.mount_point = "/var/log";
      };
    };
  }
  {
    name = "the writer of a btrfs fills every subvolume with its mount point and labels it";
    outcome = map (pattern: match pattern home_interface.writer != null) [
      ".*chown --recursive 0:0 \"[$]directory\".*"
      ".*mkdir --parents \"[$]directory/home\"\n.*"
      ".*mv \"[$]directory/var/log\" \"[$]directory/logs\".*"
      (
        ".*--label \"system\" --rootdir \"[$]directory\" "
        + "--subvol rw:home --subvol rw:logs \"[$]file\".*"
      )
    ];
    expectation = [
      true
      true
      true
      true
    ];
  }
  {
    name = "the writer moves the rest of a tree into the subvolume at the root";
    outcome = map (pattern: match pattern root_subvolume_writer != null) [
      ".*top=\"[$]directory.top\"\nmkdir \"[$]top\"\n.*"
      ".*mv \"[$]directory/var/log\" \"[$]top/logs\"\nmkdir \"[$]directory/var/log\"\n.*"
      ".*mv \"[$]directory\" \"[$]top/root\"\nmv \"[$]top\" \"[$]directory\"\n.*"
    ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "the hierarchy provides the tools of btrfs, the initramfs its module";
    outcome =
      let
        result = outcome { };
      in
      {
        programs = (head result.contributions).value.programs;
        modules = (initramfs_work result).modules.start;
        receivers = map (contribution: contribution.receiver.key) result.contributions;
      };
    expectation = {
      programs = [ "/btrfs-progs" ];
      modules = [
        "crc32c"
        "xxhash64"
        "sha256"
        "blake2b-256"
        "btrfs"
      ];
      receivers = [
        "flavors.(flavor).base.hierarchy"
        "flavors.(flavor).startup.initramfs"
      ];
    };
  }
  {
    name = "a btrfs without a mount point and subvolumes mounts nothing";
    outcome = root_steps { };
    expectation = [ ];
  }
  {
    name = "the top level mounts as the root behind the resumption";
    outcome = map step_record (root_steps {
      mount_point = "/";
      options = [ "compress=zstd" ];
    });
    expectation = [
      {
        name = "root";
        predecessors = [ "resumption" ];
        program = "/util-linux/bin/mount";
        arguments = [
          "--mkdir"
          "--types"
          "btrfs"
          "--options"
          "subvolid=5,compress=zstd"
          "PARTUUID=5f39a1fb"
          "/mnt-root"
        ];
      }
    ];
  }
  {
    name = "the top level at another path mounts behind the root";
    outcome = map step_record (root_steps {
      mount_point = "/data";
    });
    expectation = [
      {
        name = "mount /data";
        predecessors = [ "root" ];
        program = "/util-linux/bin/mount";
        arguments = [
          "--mkdir"
          "--types"
          "btrfs"
          "--options"
          "subvolid=5"
          "PARTUUID=5f39a1fb"
          "/mnt-root/data"
        ];
      }
    ];
  }
  {
    name = "a subvolume mounts with its name, the options of the file system and its own";
    outcome = map step_record (root_steps {
      options = [ "compress=zstd" ];
      subvolumes = { inherit home; };
    });
    expectation = [
      {
        name = "mount /home";
        predecessors = [ "root" ];
        program = "/util-linux/bin/mount";
        arguments = [
          "--mkdir"
          "--types"
          "btrfs"
          "--options"
          "subvol=home,compress=zstd,noatime"
          "PARTUUID=5f39a1fb"
          "/mnt-root/home"
        ];
      }
    ];
  }
  {
    name = "a subvolume that lives from the start is renewed before it mounts";
    outcome = step_names {
      mount_point = "/";
      subvolumes.root = renewed;
    };
    expectation = [
      "renewal root mount"
      "renewal root deletion"
      "renewal root creation"
      "renewal root unmount"
      "root"
    ];
  }
  {
    name = "the renewal of a subvolume deletes and creates it on the top level";
    outcome = map step_record (
      filter (step: step.name != "root") (root_steps {
        mount_point = "/";
        subvolumes.root = renewed;
      })
    );
    expectation = [
      {
        name = "renewal root mount";
        predecessors = [ "resumption" ];
        program = "/util-linux/bin/mount";
        arguments = [
          "--mkdir"
          "--types"
          "btrfs"
          "--options"
          "subvolid=5"
          "PARTUUID=5f39a1fb"
          "/mnt-renewal-root"
        ];
      }
      {
        name = "renewal root deletion";
        predecessors = [ "renewal root mount" ];
        program = "/btrfs-progs/bin/btrfs";
        arguments = [
          "subvolume"
          "delete"
          "--recursive"
          "--commit-after"
          "/mnt-renewal-root/root"
        ];
      }
      {
        name = "renewal root creation";
        predecessors = [ "renewal root deletion" ];
        program = "/btrfs-progs/bin/btrfs";
        arguments = [
          "subvolume"
          "create"
          "/mnt-renewal-root/root"
        ];
      }
      {
        name = "renewal root unmount";
        predecessors = [ "renewal root creation" ];
        program = "/util-linux/bin/umount";
        arguments = [ "/mnt-renewal-root" ];
      }
    ];
  }
  {
    name = "the root on a subvolume leaves the top level of the root unmounted";
    outcome =
      let
        result = outcome {
          mount_point = "/";
          subvolumes = {
            root = renewed;
            inherit home;
          };
        };
      in
      {
        inherit (result) errors;
        inherit (result.interface) mount_point;
        names = map (step: step.name) (initramfs_work result).steps.root;
      };
    expectation = {
      errors = [ ];
      mount_point = null;
      names = [
        "mount /home"
        "renewal root mount"
        "renewal root deletion"
        "renewal root creation"
        "renewal root unmount"
        "root"
      ];
    };
  }
  {
    name = "a subvolume at / of a btrfs that is no root is an error";
    outcome =
      map cymenixos.error.description
        (outcome {
          subvolumes.root = renewed;
        }).errors;
    expectation = [
      (
        "adapters.btrfs.subvolumes.root.mount_point: expected a mount point "
        + "other than /, since the storage states another file system as the "
        + "root, found /"
      )
    ];
  }
  {
    name = "a second subvolume at / of the root is an error";
    outcome =
      map cymenixos.error.description
        (outcome {
          mount_point = "/";
          subvolumes = {
            root = renewed;
            system = renewed;
          };
        }).errors;
    expectation = [
      (
        "adapters.btrfs.subvolumes.system.mount_point: expected a mount point "
        + "other than /, which the subvolume root states, found /"
      )
    ];
  }
  {
    name = "a subvolume of the installation has no renewal step";
    outcome = step_names { subvolumes = { inherit home; }; };
    expectation = [ "mount /home" ];
  }
  {
    name = "every mount of a btrfs retries until its device appears";
    outcome = map (step: step.retry) (root_steps {
      mount_point = "/";
      subvolumes = { inherit home; };
    });
    expectation = [
      cymenixos.storage.device_retry
      cymenixos.storage.device_retry
    ];
  }
  {
    name = "the installation of a btrfs mounts its top and every subvolume by name";
    outcome =
      let
        inherit (home_interface.installation) mount;
      in
      map (pattern: match pattern mount != null) [
        ".*\n/[)]\n *options=\"subvolid=5\".*"
        ".*\n/home[)]\n *options=\"subvol=home,noatime\".*"
        ".*\n/var/log[)]\n *options=\"subvol=logs\".*"
      ];
    expectation = [
      true
      true
      true
    ];
  }
  {
    name = "the installation of a btrfs creates only the subvolumes it lacks";
    outcome =
      let
        creation_pattern =
          ".*subvolume_names=[(]home logs[)].*"
          + "if [[] ! -d .*btrfs --quiet subvolume create.*";
      in
      match creation_pattern home_interface.installation.creation != null;
    expectation = true;
  }
]

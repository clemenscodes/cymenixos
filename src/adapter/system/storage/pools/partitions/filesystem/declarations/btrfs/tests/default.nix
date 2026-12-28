{ cymenixos }:
let
  inherit (builtins)
    elemAt
    filter
    genList
    head
    length
    match
    removeAttrs
    ;
  inherit (cymenixos) filling type;
  lib = {
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
    concatStrings = builtins.concatStringsSep "";
    optionalString = condition: text: if condition then text else "";
  };
  declaration = import ../. {
    cymenixos = cymenixos // {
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
  initramfs_work = result: head result.interface.realization.early;
  early_phases = arguments: (initramfs_work (outcome arguments)).phases;
  invocation_record = invocation: {
    inherit (invocation) program;
    arguments = map (argument: argument.text) invocation.arguments;
  };
  btrfs_mount = options: target: {
    program = "/util-linux/bin/mount";
    arguments = [
      "--mkdir"
      "--types"
      "btrfs"
      "--options"
      options
      "PARTUUID=5f39a1fb"
      target
    ];
  };
  phase_records = arguments: {
    root = map invocation_record (early_phases arguments).root;
    mounts = map invocation_record (early_phases arguments).mounts;
  };
  last_argument =
    invocation:
    (elemAt invocation.arguments (length invocation.arguments - 1)).text;
  phase_targets = phases: {
    root = map last_argument phases.root;
    mounts = map last_argument phases.mounts;
  };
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
  bootloader_identity =
    result: (head (head result.interface.realization.boot).file_systems).identity;
  channel_names =
    result:
    let
      offer_presence = channel: result.interface.realization.${channel} != [ ];
    in
    filter offer_presence declaration.realizations;
in
[
  {
    name =
      "a btrfs hands the bootloader its mounts as mounts of the initramfs, "
      + "so nothing of the start waits for them";
    outcome = map (
      file_system: file_system.mount_stage
    ) (head identified.interface.realization.boot).file_systems;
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
    name = "the declaration of btrfs offers the channels early, root, boot and probes";
    outcome = declaration.realizations;
    expectation = [
      "early"
      "root"
      "boot"
      "probes"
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
    name = "a subvolume retains its options empty and lives for the installation";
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
      "swap_file"
      "realization"
    ];
    expectation = {
      format = "btrfs";
      device = "PARTUUID=5f39a1fb";
      mount_point = "/";
      mount_stage = "initramfs";
      subvolumes = {
        home.mount_point = "/home";
        logs.mount_point = "/var/log";
      };
      renewed_mount_points = [ ];
    };
  }
  {
    name = "the interface of a btrfs states the mount point of a subvolume a start empties";
    outcome =
      (outcome {
        mount_point = "/";
        subvolumes = {
          root = renewed;
          logs.mount_point = "/var/log";
        };
      }).interface.renewed_mount_points;
    expectation = [ "/" ];
  }
  {
    name = "the swap file of a btrfs is created and located by the tools of btrfs";
    outcome =
      let
        inherit (home_interface) swap_file;
        creation_pattern = ".*btrfs filesystem mkswapfile --size \"[$]2\" \"[$]1\".*";
        offset_pattern = ".*btrfs inspect-internal map-swapfile --resume-offset \"[$]1\".*";
      in
      {
        creation = match creation_pattern swap_file.creation != null;
        offset = match offset_pattern swap_file.offset != null;
      };
    expectation = {
      creation = true;
      offset = true;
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
    name = "the root provides the tools of btrfs, the initramfs its module";
    outcome =
      let
        result = outcome { };
      in
      {
        inherit (head result.interface.realization.root) programs;
        modules = (initramfs_work result).modules.start;
        channels = channel_names result;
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
      channels = [
        "early"
        "root"
      ];
    };
  }
  {
    name = "a btrfs without a mount point and subvolumes mounts nothing";
    outcome = phase_records { };
    expectation = {
      root = [ ];
      mounts = [ ];
    };
  }
  {
    name = "the top level mounts as the root, in the phase of the root";
    outcome = phase_records {
      mount_point = "/";
      options = [ "compress=zstd" ];
    };
    expectation = {
      mounts = [ ];
      root = [ (btrfs_mount "subvolid=5,compress=zstd" "/sysroot") ];
    };
  }
  {
    name = "the top level at another path mounts in the phase of the mounts below the root";
    outcome = phase_records {
      mount_point = "/data";
    };
    expectation = {
      root = [ ];
      mounts = [ (btrfs_mount "subvolid=5" "/sysroot/data") ];
    };
  }
  {
    name = "a subvolume mounts with its name, the options of the file system and its own";
    outcome = phase_records {
      options = [ "compress=zstd" ];
      subvolumes = { inherit home; };
    };
    expectation = {
      root = [ ];
      mounts = [
        (btrfs_mount "subvol=home,compress=zstd,noatime" "/sysroot/home")
      ];
    };
  }
  {
    name = "a subvolume that lives from the start is renewed before it mounts";
    outcome =
      map (record: record.program)
        (phase_records {
          mount_point = "/";
          subvolumes.root = renewed;
        }).root;
    expectation = [
      "/util-linux/bin/mount"
      "/btrfs-progs/bin/btrfs"
      "/btrfs-progs/bin/btrfs"
      "/util-linux/bin/umount"
      "/util-linux/bin/mount"
    ];
  }
  {
    name = "the renewal of a subvolume deletes and creates it on the top level";
    outcome =
      let
        records =
          (phase_records {
            mount_point = "/";
            subvolumes.root = renewed;
          }).root;
      in
      genList (elemAt records) 4;
    expectation = [
      {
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
        program = "/btrfs-progs/bin/btrfs";
        arguments = [
          "subvolume"
          "create"
          "/mnt-renewal-root/root"
        ];
      }
      {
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
        targets = phase_targets (initramfs_work result).phases;
      };
    expectation = {
      errors = [ ];
      mount_point = null;
      targets = {
        root = [
          "/mnt-renewal-root"
          "/mnt-renewal-root/root"
          "/mnt-renewal-root/root"
          "/mnt-renewal-root"
          "/sysroot"
        ];
        mounts = [ "/sysroot/home" ];
      };
    };
  }
  {
    name = "the mounts below the root follow their enclosing mount points";
    outcome = phase_targets (early_phases {
      mount_point = "/data";
      subvolumes = {
        cache.mount_point = "/data/cache";
        archive.mount_point = "/archive";
      };
    });
    expectation = {
      root = [ ];
      mounts = [
        "/sysroot/archive"
        "/sysroot/data"
        "/sysroot/data/cache"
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
    name = "a subvolume of the installation has no renewal";
    outcome = phase_targets (early_phases {
      subvolumes = { inherit home; };
    });
    expectation = {
      root = [ ];
      mounts = [ "/sysroot/home" ];
    };
  }
  {
    name = "every mount of a btrfs retries until its device appears";
    outcome =
      let
        phases = early_phases {
          mount_point = "/";
          subvolumes = { inherit home; };
        };
      in
      map (invocation: invocation.retry) (phases.root ++ phases.mounts);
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

{ cymenixos }:
let
  inherit (builtins)
    concatMap
    elemAt
    filter
    head
    match
    ;
  lib = {
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
    optionalString = condition: text: if condition then text else "";
  };
  declaration = import ../. {
    cymenixos = cymenixos // {
      packages = {
        inherit lib;
        util-linux = "/util-linux";
        coreutils = "/coreutils";
        e2fsprogs = "/e2fsprogs";
        writeShellApplication = application: {
          outPath = "/${application.name}";
          inherit (application) runtimeInputs text;
        };
      };
    };
  };
  plain_device = {
    path = "PARTUUID=5f39a1fb";
    firmware_drivers = null;
  };
  outcome =
    {
      mount_point,
      options ? [ ],
      owner ? null,
      device ? plain_device,
      uuid ? null,
    }:
    declaration.implementation {
      node = { inherit mount_point options owner; };
      settings = { inherit uuid; };
      inherit device;
      entries.partition = "data";
      entry_path = [ ];
    };
  channel_names =
    result:
    let
      offer_presence = channel: result.interface.realization.${channel} != [ ];
    in
    filter offer_presence declaration.realizations;
  invocation_record = invocation: {
    inherit (invocation) program;
    arguments = map (argument: argument.text) invocation.arguments;
  };
  mount_record = mount: {
    inherit (mount) mount_point;
    invocations = map invocation_record mount.invocations;
  };
  root = outcome { mount_point = "/"; };
  data = outcome { mount_point = "/data"; };
  owned_data = outcome {
    mount_point = "/data";
    owner = "alice";
  };
  transition_invocations =
    result:
    concatMap (
      value: value.phases.transition or [ ]
    ) result.interface.realization.root;
  identified_uuid = "3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
  identified_interface =
    (import ../. {
      cymenixos = cymenixos // {
        packages = {
          inherit lib;
          util-linux = "/util-linux";
          coreutils = "/coreutils";
          e2fsprogs = "/e2fsprogs";
          writeShellApplication = application: { outPath = application.text; };
        };
      };
    }).implementation
      {
        node = {
          mount_point = "/data";
          options = [ ];
        };
        settings.uuid = identified_uuid;
        device = plain_device;
        entries.partition = "data";
        entry_path = [ ];
      };
  installation = identified_interface.interface.installation;
  presence = pattern: text: match pattern text != null;
  creation_pattern =
    ".*mke2fs -q -t ext4 -b 4096 -L \"data\" -U ${identified_uuid}"
    + " \"[$]device\".*";
  migration_pattern = ".*e2fsck -f -p .*tune2fs -U ${identified_uuid} \"[$]device\".*";
  identified = outcome {
    mount_point = "/boot";
    uuid = identified_uuid;
  };
  bootloader_identity =
    result: (head (head result.interface.realization.boot).file_systems).identity;
in
[
  {
    name =
      "an ext4 of a declared UUID is created and written with it, migrated to it where it"
      + " has another, and found by it";
    outcome = {
      writer = presence (
        ".*mke2fs -q -t ext4 -b 4096 -d \"[$]directory\" -L \"data\" -U ${identified_uuid}"
        + " \"[$]file\".*"
      ) identified_interface.interface.writer;
      creation = presence creation_pattern installation.creation;
      probe = presence ".*signature-probe \"[$]1\" ext4 ${identified_uuid}\n.*" installation.probe;
      migration = presence migration_pattern installation.migration;
      identity = bootloader_identity identified;
    };
    expectation = {
      writer = true;
      creation = true;
      probe = true;
      migration = true;
      identity = {
        kind = "uuid";
        value = identified_uuid;
      };
    };
  }
  {
    name = "a file system with an owner gives its mount point to that owner at every activation";
    outcome = {
      owned_invocations = map invocation_record (transition_invocations owned_data);
      plain_invocations = transition_invocations data;
    };
    expectation = {
      owned_invocations = [
        {
          program = "/mount-ownership/bin/mount-ownership";
          arguments = [
            "alice"
            "/data"
          ];
        }
      ];
      plain_invocations = [ ];
    };
  }
  {
    name = "the declaration of ext4 offers the channels early, root, boot and probes";
    outcome = declaration.realizations;
    expectation = [
      "early"
      "root"
      "boot"
      "probes"
    ];
  }
  {
    name = "the interface of an ext4 states its device and its mount point";
    outcome = removeAttrs data.interface [ "realization" ];
    expectation = {
      format = "ext4";
      device = "PARTUUID=5f39a1fb";
      mount_point = "/data";
      mount_stage = "start";
      subvolumes = { };
      writer = "/ext4-writer/bin/ext4-writer";
      installation = {
        probe = "/ext4-probe/bin/ext4-probe";
        migration = null;
        creation = "/ext4-creation/bin/ext4-creation";
        mount = "/ext4-mount/bin/ext4-mount";
        growth = "/ext4-growth/bin/ext4-growth";
        shrinkage = "/ext4-shrinkage/bin/ext4-shrinkage";
      };
    };
  }
  {
    name = "the writer of an ext4 gives every file to root and labels it by its partition";
    outcome =
      let
        text_declaration = import ../. {
          cymenixos = cymenixos // {
            packages = {
              inherit lib;
              util-linux = "/util-linux";
              coreutils = "/coreutils";
              e2fsprogs = "/e2fsprogs";
              writeShellApplication = application: { outPath = application.text; };
            };
          };
        };
        writer_text =
          (text_declaration.implementation {
            node = {
              mount_point = "/data";
              options = [ ];
            };
            settings.uuid = null;
            device = plain_device;
            entries.partition = "data";
            entry_path = [ ];
          }).interface.writer;
      in
      map (pattern: match pattern writer_text != null) [
        ".*chown --recursive 0:0 \"[$]directory\".*"
        ".*mke2fs -q -t ext4 -b 4096 -d \"[$]directory\" -L \"data\" \"[$]file\".*"
      ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "an ext4 on the root offers the channels early, boot and probes";
    outcome = channel_names root;
    expectation = [
      "early"
      "boot"
      "probes"
    ];
  }
  {
    name = "an ext4 elsewhere offers the channels early, root, boot and probes";
    outcome = channel_names data;
    expectation = [
      "early"
      "root"
      "boot"
      "probes"
    ];
  }
  {
    name = "an ext4 offers the probe of its mount point and its format";
    outcome = map (probe: {
      inherit (probe) name;
      arguments = map (argument: argument.text) probe.invocation.arguments;
    }) (builtins.head data.interface.realization.probes).probes;
    expectation = [
      {
        name = "file_system";
        arguments = [
          "/data"
          "ext4"
          ""
          ""
        ];
      }
    ];
  }
  {
    name = "an ext4 without a mount point offers nothing";
    outcome = channel_names (outcome {
      mount_point = null;
    });
    expectation = [ ];
  }
  {
    name = "the initramfs loads ext4 and mounts the root in the phase of the root";
    outcome =
      let
        work = head root.interface.realization.early;
      in
      {
        modules = work.modules.start;
        root = map invocation_record work.phases.root;
      };
    expectation = {
      modules = [ "ext4" ];
      root = [
        {
          program = "/util-linux/bin/mount";
          arguments = [
            "--types"
            "ext4"
            "PARTUUID=5f39a1fb"
            "/sysroot"
          ];
        }
      ];
    };
  }
  {
    name = "the mount of the root retries until its device appears";
    outcome = (head (head root.interface.realization.early).phases.root).retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "the options of an ext4 join into one argument";
    outcome =
      let
        result = outcome {
          mount_point = "/data";
          options = [
            "noatime"
            "discard"
          ];
        };
      in
      map mount_record (head result.interface.realization.root).mounts;
    expectation = [
      {
        mount_point = "/data";
        invocations = [
          {
            program = "/util-linux/bin/mount";
            arguments = [
              "--mkdir"
              "--types"
              "ext4"
              "--options"
              "noatime,discard"
              "PARTUUID=5f39a1fb"
              "/data"
            ];
          }
        ];
      }
    ];
  }
  {
    name = "the mount of another directory retries too";
    outcome =
      (head (elemAt (head data.interface.realization.root).mounts 0).invocations)
      .retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "the installation of an ext4 labels it by its partition and mounts it with its options";
    outcome =
      let
        text_declaration = import ../. {
          cymenixos = cymenixos // {
            packages = {
              inherit lib;
              util-linux = "/util-linux";
              coreutils = "/coreutils";
              e2fsprogs = "/e2fsprogs";
              writeShellApplication = application: { outPath = application.text; };
            };
          };
        };
        installation =
          (text_declaration.implementation {
            node = {
              mount_point = "/data";
              options = [ "noatime" ];
            };
            settings.uuid = null;
            device = plain_device;
            entries.partition = "data";
            entry_path = [ ];
          }).interface.installation;
        creation_pattern = ".*mke2fs -q -t ext4 -b 4096 -L \"data\" \"[$]device\".*";
        mount_pattern = ".*mount --mkdir --types ext4 --options noatime \"[$]device\".*";
      in
      {
        creation = match creation_pattern installation.creation != null;
        mount = match mount_pattern installation.mount != null;
      };
    expectation = {
      creation = true;
      mount = true;
    };
  }
]

{ cymenixos }:
let
  inherit (builtins)
    concatMap
    elemAt
    filter
    head
    match
    ;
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
    optionalString = condition: text: if condition then text else "";
  };
  declaration = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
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
    step = null;
    firmware_drivers = null;
  };
  opened_device = {
    path = "/dev/mapper/system-vault";
    step = "unlocking system-vault";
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
  receiver_keys =
    result: map (contribution: contribution.receiver.key) result.contributions;
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
  root = outcome { mount_point = "/"; };
  data = outcome { mount_point = "/data"; };
  owned_data = outcome {
    mount_point = "/data";
    owner = "alice";
  };
  transition_steps =
    result:
    concatMap (
      contribution: contribution.value.steps.transition or [ ]
    ) result.contributions;
  identified_uuid = "3f8e1c2a-5b7d-4e9f-8a1b-2c3d4e5f6a7b";
  identified_interface =
    (import ../. {
      cymenixos = cymenixos // {
        inherit ports;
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
    result:
    let
      bootloader_presence =
        contribution: contribution.receiver.key == "system.startup.bootloader";
    in
    (head (head (filter bootloader_presence result.contributions))
      .value.file_systems).identity;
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
      owned = map step_record (transition_steps owned_data);
      plain = transition_steps data;
    };
    expectation = {
      owned = [
        {
          name = "ownership /data";
          predecessors = [ "activation" ];
          program = "/coreutils/bin/chown";
          arguments = [
            "alice"
            "/data"
          ];
        }
      ];
      plain = [ ];
    };
  }
  {
    name = "the declaration of ext4 reaches the initramfs, the hierarchy and the bootloader";
    outcome = map (receiver: receiver.key) declaration.receivers;
    expectation = [
      "flavors.(flavor).startup.initramfs"
      "flavors.(flavor).base.hierarchy"
      "system.startup.bootloader"
    ];
  }
  {
    name = "the interface of an ext4 states its device and its mount point";
    outcome = data.interface;
    expectation = {
      format = "ext4";
      device = "PARTUUID=5f39a1fb";
      mount_point = "/data";
      mount_plan = "start";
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
            inherit ports;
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
    name = "an ext4 on the root reaches the initramfs and the bootloader";
    outcome = receiver_keys root;
    expectation = [
      "flavors.(flavor).startup.initramfs"
      "system.startup.bootloader"
    ];
  }
  {
    name = "an ext4 elsewhere reaches the hierarchy and the bootloader";
    outcome = receiver_keys data;
    expectation = [
      "flavors.(flavor).base.hierarchy"
      "system.startup.bootloader"
    ];
  }
  {
    name = "an ext4 without a mount point contributes nothing";
    outcome = (outcome { mount_point = null; }).contributions;
    expectation = [ ];
  }
  {
    name = "the initramfs loads ext4 and mounts the root behind the resumption";
    outcome =
      let
        work = (head root.contributions).value;
      in
      {
        modules = work.modules.start;
        steps = map step_record work.steps.root;
      };
    expectation = {
      modules = [ "ext4" ];
      steps = [
        {
          name = "root";
          predecessors = [ "resumption" ];
          program = "/util-linux/bin/mount";
          arguments = [
            "--types"
            "ext4"
            "PARTUUID=5f39a1fb"
            "/mnt-root"
          ];
        }
      ];
    };
  }
  {
    name = "the mount of the root retries until its device appears";
    outcome = (head (head root.contributions).value.steps.root).retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "the mount of the root waits for the step that opens its device";
    outcome =
      (head
        (head
          (outcome {
            mount_point = "/";
            device = opened_device;
          }).contributions
        ).value.steps.root
      ).predecessors;
    expectation = [
      "resumption"
      "unlocking system-vault"
    ];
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
      map step_record (head result.contributions).value.steps.start;
    expectation = [
      {
        name = "mount /data";
        predecessors = [ "activation" ];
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
  {
    name = "the mount of another directory retries too";
    outcome = (elemAt (head data.contributions).value.steps.start 0).retry;
    expectation = cymenixos.storage.device_retry;
  }
  {
    name = "the installation of an ext4 labels it by its partition and mounts it with its options";
    outcome =
      let
        text_declaration = import ../. {
          cymenixos = cymenixos // {
            inherit ports;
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

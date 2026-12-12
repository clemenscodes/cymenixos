{ cymenixos }:
let
  inherit (builtins)
    elemAt
    filter
    head
    match
    ;
  presence = pattern: text: match pattern text != null;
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
    toUpper = _: "EFI_SYSTEM";
  };
  text_packages = {
    inherit lib;
    util-linux = "/util-linux";
    coreutils = "/coreutils";
    dosfstools = "/dosfstools";
    mtools = "/mtools";
    writeShellApplication = application: { outPath = application.text; };
  };
  declaration = import ../. {
    cymenixos = cymenixos // {
      inherit ports;
      packages = text_packages;
    };
  };
  device = {
    path = "PARTUUID=5f39a1fb";
    step = null;
    firmware_drivers = null;
  };
  identified_outcome =
    volume_identifier: mount_point:
    declaration.implementation {
      node = {
        inherit mount_point;
        options = [ "umask=0077" ];
        owner = null;
      };
      settings = { inherit volume_identifier; };
      inherit device;
      entries.partition = "efi_system";
      entry_path = [ ];
    };
  outcome = identified_outcome null;
  system_partition = outcome "/efi";
  identified_partition = identified_outcome "1A2B-3C4D" "/efi";
  bootloader_value =
    result:
    (head (
      filter (
        contribution: contribution.receiver.key == "system.startup.bootloader"
      ) result.contributions
    )).value;
  step_record = step: {
    inherit (step) name predecessors;
    inherit (step.invocation) program;
    arguments = map (argument: argument.text) step.invocation.arguments;
  };
in
[
  {
    name =
      "a vfat of a declared volume identifier is created and written with it, migrated to it"
      + " where it has another, and found by it";
    outcome = {
      creation = presence ".*mkfs.vfat -F 32 -n \"EFI_SYSTEM\" -i 1A2B3C4D .*" (
        toString identified_partition.interface.installation.creation
      );
      writer = presence ".*mkfs.vfat -F 32 -n \"EFI_SYSTEM\" -i 1A2B3C4D .*" (
        toString identified_partition.interface.writer
      );
      probe = presence ".*signature-probe \"[$]1\" vfat 1A2B-3C4D\n.*" (
        toString identified_partition.interface.installation.probe
      );
      migration = presence ".*mlabel -i \"[$]device\" -N 1A2B3C4D .*::EFI_SYSTEM.*" (
        toString identified_partition.interface.installation.migration
      );
      inherit (head (bootloader_value identified_partition).file_systems) identity;
    };
    expectation = {
      creation = true;
      writer = true;
      probe = true;
      migration = true;
      identity = {
        kind = "uuid";
        value = "1A2B-3C4D";
      };
    };
  }
  {
    name = "a vfat without a volume identifier has no migration and no identity";
    outcome = {
      inherit (system_partition.interface.installation) migration;
      inherit (head (bootloader_value system_partition).file_systems) identity;
    };
    expectation = {
      migration = null;
      identity = null;
    };
  }
  {
    name = "a volume identifier of the wrong form is an error at its setting";
    outcome = map cymenixos.error.description (identified_outcome "1a2b3c4d" "/efi")
    .errors;
    expectation = [
      (
        "adapters.vfat.volume_identifier: expected a volume identifier of vfat in uppercase,"
        + " such as 1A2B-3C4D, found 1a2b3c4d"
      )
    ];
  }
  {
    name = "a vfat states its format, device, mount point and the plan that mounts it";
    outcome = {
      inherit (system_partition.interface)
        format
        device
        mount_point
        mount_plan
        ;
    };
    expectation = {
      format = "vfat";
      device = "PARTUUID=5f39a1fb";
      mount_point = "/efi";
      mount_plan = "start";
    };
  }
  {
    name = "the writer of a vfat formats FAT32 with the label of its partition and copies the tree";
    outcome =
      map (pattern: match pattern system_partition.interface.writer != null)
        [
          ".*mkfs.vfat -F 32 -n \"EFI_SYSTEM\" \"[$]file\".*"
          ".*mcopy -s -p -m -i \"[$]file\".*"
        ];
    expectation = [
      true
      true
    ];
  }
  {
    name = "the installation of a vfat formats the device and mounts it with its options";
    outcome =
      let
        inherit (system_partition.interface) installation;
        creation_pattern = ".*mkfs.vfat -F 32 -n \"EFI_SYSTEM\" \"[$]device\".*";
        mount_pattern = ".*mount --mkdir --types vfat --options umask=0077 \"[$]device\".*";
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
  {
    name = "the initramfs loads the modules of FAT and the activation mounts the partition";
    outcome = {
      modules = (head system_partition.contributions).value.modules.start;
      steps = map step_record (elemAt system_partition.contributions 1)
      .value.steps.start;
    };
    expectation = {
      modules = [
        "vfat"
        "nls_cp437"
        "nls_iso8859_1"
      ];
      steps = [
        {
          name = "mount /efi";
          predecessors = [ "activation" ];
          program = "/util-linux/bin/mount";
          arguments = [
            "--mkdir"
            "--types"
            "vfat"
            "--options"
            "umask=0077"
            "PARTUUID=5f39a1fb"
            "/efi"
          ];
        }
      ];
    };
  }
  {
    name = "a vfat without a mount point contributes nothing";
    outcome = (outcome null).contributions;
    expectation = [ ];
  }
  {
    name = "a vfat at the root is a type mismatch and contributes nothing";
    outcome =
      let
        result = outcome "/";
      in
      {
        errors = map (entry: entry.variant) result.errors;
        inherit (result) contributions;
      };
    expectation = {
      errors = [ "type_mismatch" ];
      contributions = [ ];
    };
  }
]

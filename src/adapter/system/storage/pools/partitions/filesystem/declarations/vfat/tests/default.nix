{ cymenixos }:
let
  inherit (builtins)
    concatMap
    head
    match
    tail
    ;
  presence = pattern: text: match pattern text != null;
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
      packages = text_packages;
    };
  };
  device = {
    path = "PARTUUID=5f39a1fb";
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
  bootloader_value = result: head result.interface.realization.boot;
  offered_values =
    result:
    let
      channel_values = channel: result.interface.realization.${channel} or [ ];
    in
    concatMap channel_values declaration.realizations;
  invocation_record = invocation: {
    inherit (invocation) program;
    arguments = map (argument: argument.text) invocation.arguments;
  };
  mount_record = mount: {
    inherit (mount) mount_point;
    invocations = map invocation_record (tail mount.invocations);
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
    name = "a vfat states its format, device, mount point and the stage that mounts it";
    outcome = {
      inherit (system_partition.interface)
        format
        device
        mount_point
        mount_stage
        ;
    };
    expectation = {
      format = "vfat";
      device = "PARTUUID=5f39a1fb";
      mount_point = "/efi";
      mount_stage = "start";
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
      modules = (head system_partition.interface.realization.early).modules.start;
      mounts = map mount_record (head system_partition.interface.realization.root)
      .mounts;
    };
    expectation = {
      modules = [
        "vfat"
        "nls_cp437"
        "nls_iso8859_1"
      ];
      mounts = [
        {
          mount_point = "/efi";
          invocations = [
            {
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
        }
      ];
    };
  }
  {
    name = "a vfat is repaired before it is mounted, and both wait for its device";
    outcome =
      let
        root = head system_partition.interface.realization.root;
        inherit (head root.mounts) invocations;
        repair = head invocations;
      in
      {
        program = presence ".*fsck[.]fat -a .*/bin/vfat-repair" repair.program;
        inherit (invocation_record repair) arguments;
        retries = map (invocation: invocation ? retry) invocations;
      };
    expectation = {
      program = true;
      arguments = [ "PARTUUID=5f39a1fb" ];
      retries = [
        true
        true
      ];
    };
  }
  {
    name = "a vfat without a mount point offers nothing";
    outcome = offered_values (outcome null);
    expectation = [ ];
  }
  {
    name = "a vfat at the root is a type mismatch and offers nothing";
    outcome =
      let
        result = outcome "/";
      in
      {
        errors = map (entry: entry.variant) result.errors;
        values = offered_values result;
      };
    expectation = {
      errors = [ "type_mismatch" ];
      values = [ ];
    };
  }
]

{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    filter
    head
    length
    listToAttrs
    toJSON
    toString
    ;
  inherit (cymenixos)
    adapter
    error
    packages
    ports
    process
    ;
  inherit (packages) busybox lib;
  inherit (cymenixos.linux.structures.channels) boot_partitions;
  inherit (lib) concatMap optional optionals;
  retry = cymenixos.storage.device_retry;
  link_directory = "/dev/disk/by-serial";
  table_probe = packages.writeShellApplication {
    name = "entire-disk-probe";
    runtimeInputs = [ packages.util-linux ];
    text = ''
      for disk in "$@"; do
        disk_table=$(lsblk --nodeps --noheadings --raw --output PTTYPE "$disk")
        if [ -n "$disk_table" ]; then
          echo "probe: the disk $disk has the partition table $disk_table"
          exit 1
        fi
      done
    '';
  };
  link_text = ''
    set -e
    export PATH=${busybox}/bin
    serial="$1"
    namespace="$2"
    link="$3"
    target=""
    for candidate in /dev/disk/by-id/*; do
      name="''${candidate##*/}"
      stem="$name"
      case "$name" in
      *-[0-9]*:[0-9]*) stem="''${name%-*}" ;;
      esac
      case "$stem" in
      *-part[0-9]*) continue ;;
      esac
      if [ -n "$namespace" ]; then
        case "$stem" in
        *_"$serial"_"$namespace") target="$candidate" ;;
        esac
      else
        case "$stem" in
        *_"$serial" | *-"$serial") target="$candidate" ;;
        esac
      fi
    done
    if [ -z "$target" ]; then
      echo "error: disk-link: no disk with serial $serial among" /dev/disk/by-id/* >&2
      exit 1
    fi
    device=$(readlink -f "$target")
    mkdir -p "''${link%/*}"
    ln -s -f -n "$device" "$link"
    echo "disk-link: $link to $device"
  '';
  setting_error =
    {
      name,
      setting,
      expectation,
      finding,
    }:
    error.mismatch.type {
      path = [
        "partitions"
        name
        setting
      ];
      inherit expectation finding;
    };
  partition_errors =
    name: partition:
    optional (partition.position != 1) (setting_error {
      inherit name;
      setting = "position";
      expectation = "the position 1, the only one on a disk without a table";
      finding = "the position ${toString partition.position}";
    })
    ++ optional (partition.size != "100%") (setting_error {
      inherit name;
      setting = "size";
      expectation = "100%, since the partition is the entire disk";
      finding = partition.size;
    })
    ++ optional (partition.preservation != null) (setting_error {
      inherit name;
      setting = "preservation";
      expectation = "no preservation, since the pool takes the entire disk";
      finding = "a foreign partition";
    });
  boot_error =
    location:
    error.mismatch.type {
      path = [ "partitions" ];
      expectation = "no location of the bootloader, since a table is absent";
      finding =
        if location.partition == null then
          "the location of the BIOS boot in the gap of the table"
        else
          "the partition ${location.partition} the bootloader names";
    };
  count_error =
    names:
    error.mismatch.type {
      path = [ "partitions" ];
      expectation = "a single partition, the entire disk";
      finding = "the partitions ${concatStringsSep ", " names}";
    };
  pool_outcome =
    {
      node,
      entries,
      dependencies,
      ...
    }:
    let
      inherit (entries) pool;
      roles = node.disks;
      partitions = dependencies.partitions.entries;
      names = attrNames partitions;
      disk = role: dependencies.disks.entries.${role} or { };
      serial = role: (disk role).serial or role;
      namespace_text =
        role:
        let
          namespace = (disk role).namespace or null;
        in
        if namespace == null then "" else toString namespace;
      link_name =
        role:
        if namespace_text role == "" then
          serial role
        else
          "${serial role}_${namespace_text role}";
      link_path = role: "${link_directory}/${link_name role}";
      role_device = role: {
        path = link_path role;
        firmware_drivers = null;
      };
      absent_device = {
        path = "";
        firmware_drivers = null;
      };
      link_invocation =
        role:
        let
          invocation = process.invocation "${busybox}/bin/busybox" [
            "sh"
            "-c"
            link_text
            "disk-link"
            (serial role)
            (namespace_text role)
            (link_path role)
          ];
        in
        invocation // { inherit retry; };
      role_entry = role: {
        name = role;
        value = link_name role;
      };
      role_identifiers = listToAttrs (map role_entry roles);
      first_identifier = if roles == [ ] then "" else link_name (head roles);
      first_device = if roles == [ ] then absent_device else role_device (head roles);
      partition_record = name: {
        inherit name;
        inherit (partitions.${name}) position size;
        index = 1;
        ownership = "system";
        identifiers = role_identifiers;
        identifier = first_identifier;
      };
      device = name: {
        inherit name;
        value = first_device;
      };
      ciphertext_presence = name: partitions.${name}.encryption;
      stated_partition_errors = name: partition_errors name partitions.${name};
      boot_locations = cymenixos.linux.offer_values dependencies.realizations.boot_partitions;
      named_locations = concatMap (boot_location: [
        boot_location.efi_system
        boot_location.bios_boot
      ]) boot_locations;
      pool_locations = filter (
        location: location != null && location.pool == pool
      ) named_locations;
      encrypted_copy = role: {
        inherit role;
        device = {
          inherit (role_device role) path;
        };
      };
      encrypted_location = name: {
        location = [
          pool
          name
        ];
        copies = map encrypted_copy roles;
      };
      encrypted_locations = map encrypted_location (filter ciphertext_presence names);
      unlocking_work = optional (encrypted_locations != [ ]) {
        locations = encrypted_locations;
      };
      early_work = optional (names != [ ] && roles != [ ]) {
        phases.block_device = [
          {
            location = [ pool ];
            stage = "presence";
            invocations = map link_invocation roles;
          }
        ];
      };
      description =
        role:
        toJSON {
          table = "entire_disk";
          reference = "identifier";
          identifier = link_name role;
          partitions = [ ];
        };
      table_entry = role: {
        name = role;
        value = description role;
      };
      errors =
        optional (length names > 1) (count_error names)
        ++ concatMap stated_partition_errors names
        ++ map boot_error pool_locations;
    in
    {
      inherit errors;
      interface = {
        inherit (node) disks;
        partitions = map partition_record names;
        devices = listToAttrs (map device names);
        tables = listToAttrs (map table_entry roles);
        realization = {
          probes = optionals (errors == [ ]) [
            {
              probes = [
                {
                  name = "partition_table";
                  invocation = process.invocation "${table_probe}/bin/entire-disk-probe" (
                    map link_path roles
                  );
                  expectation = "no partition table on the disks of the pool ${pool}";
                }
              ];
            }
          ];
          unlocking = optionals (errors == [ ]) unlocking_work;
          early = optionals (errors == [ ]) early_work;
        };
      };
    };
in
adapter {
  port = ports.system.storage.pools;
  name = "entire_disk";
  kernel_interfaces = [ "linux" ];
  required_realizations = [ "unlocking" ];
  dependencies.realizations = {
    boot_partitions = cymenixos.type.realizations "boot_partitions" boot_partitions;
  };
  realizations = [
    "unlocking"
    "early"
    "probes"
  ];
  implementation = cymenixos.linux.location_devices.implementation.pool {
    inherit (ports.system.hardware.disks) key;
    implementation = pool_outcome;
  };
}

{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    filter
    length
    mapAttrs
    readFile
    replaceStrings
    tail
    ;
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    process
    ;
  inherit (packages.lib) concatStrings escapeShellArg;
  inherit (packages)
    btrfs-progs
    coreutils
    e2fsprogs
    gnugrep
    device_mapper_rules
    gzip
    lvm2
    util-linux
    writeShellApplication
    writeText
    ;
  mapper_text = replaceStrings [ "-" ] [ "--" ];
  resize_helper = "${lvm2.scripts}/libexec/lvresize_fs_helper";
  configuration = writeText "lvm.conf" ''
    config {}
    global/lvresize_fs_helper_executable = ${resize_helper}
  '';
  writer_program =
    group_name:
    writeShellApplication {
      name = "lvm-writer";
      runtimeInputs = [
        coreutils
        gzip
      ];
      text = "group_name=${escapeShellArg group_name}\n" + readFile ./writer.sh;
    };
  overhead_mebibytes = 5;
  status = cymenixos.storage.installation_status;
  signature_probe = cymenixos.linux.signature_probe { inherit cymenixos; };
  lvm_configuration = escapeShellArg (
    "activation { udev_sync = 0 udev_rules = 0 } "
    + "devices { obtain_device_list_from_udev = 0 }"
  );
  lvm_text = ''
    lvm_configuration=${lvm_configuration}
    lvm_listing() {
      lvm "$1" --config "$lvm_configuration" --noheadings --options "$2" "''${@:3}" |
        tr --delete ' '
    }
  '';
  volume_size_presence = volume: (volume.size or null) != null;
  growth_presence = volume: (volume.growth or null) != null;
  growth_case =
    group_name: volume_name: volume:
    let
      device = "/dev/mapper/${mapper_text group_name}-${mapper_text volume_name}";
    in
    ''
      ${escapeShellArg device})
        step=${escapeShellArg volume.growth.step}
        limit=${escapeShellArg volume.growth.limit}
        ;;
    '';
  growth_program =
    { group_name, volumes }:
    let
      grown_names = filter (name: growth_presence volumes.${name}) (
        attrNames volumes
      );
      cases = concatStrings (
        map (name: growth_case group_name name volumes.${name}) grown_names
      );
    in
    writeShellApplication {
      name = "lvm-volume-growth";
      runtimeInputs = [
        btrfs-progs
        coreutils
        e2fsprogs
        lvm2.bin
        util-linux
      ];
      text = ''
        ${lvm_text}mount_point="$1"
        if ! source=$(findmnt --noheadings --output SOURCE --target "$mount_point"); then
          exit 3
        fi
        device=$(readlink --canonicalize "$source")
        step=""
        limit=""
        volume_device=""
        candidates=(${
          concatStringsSep " " (
            map (
              name: escapeShellArg "/dev/mapper/${mapper_text group_name}-${mapper_text name}"
            ) grown_names
          )
        })
        for candidate in "''${candidates[@]}"; do
          if [ "$(readlink --canonicalize "$candidate")" = "$device" ]; then
            volume_device="$candidate"
            case "$candidate" in
            ${cases}esac
            break
          fi
        done
        if [ -z "$step" ]; then
          exit 3
        fi
        current_bytes=$(blockdev --getsize64 "$volume_device")
        step_bytes=$(numfmt --from=iec "$step")
        limit_bytes=$(numfmt --from=iec "$limit")
        if [ "$current_bytes" -ge "$limit_bytes" ]; then
          exit 3
        fi
        target_bytes=$((current_bytes + step_bytes))
        if [ "$target_bytes" -gt "$limit_bytes" ]; then
          target_bytes="$limit_bytes"
        fi
        lvm lvextend --quiet --quiet --config "$lvm_configuration" --size "''${target_bytes}b" \
          "$volume_device"
        lvm vgmknodes --quiet --quiet --config "$lvm_configuration"
        format=$(findmnt --noheadings --output FSTYPE --target "$mount_point")
        case "$format" in
        ext2 | ext3 | ext4)
          resize2fs "$volume_device"
          ;;
        btrfs)
          btrfs filesystem resize max "$mount_point"
          ;;
        *)
          echo "error: lvm-volume-growth: no growth of $format on $volume_device" >&2
          exit 1
          ;;
        esac
      '';
    };
  reserve_program =
    {
      volume_name,
      device,
      reserve,
      growth,
    }:
    writeShellApplication {
      name = "lvm-volume-reserve-${volume_name}";
      runtimeInputs = [
        coreutils
        util-linux
      ];
      text = ''
        reserve_bytes=$(numfmt --from=iec ${escapeShellArg reserve})
        device=${escapeShellArg device}
        while true; do
          if mount_point=$(findmnt --noheadings --first-only -o TARGET --source "$device"); then
            available_bytes=$(df --output=avail --block-size=1 "$mount_point" | tail --lines 1)
            if [ "$available_bytes" -lt "$reserve_bytes" ]; then
              ${growth} "$mount_point" || true
            fi
          fi
          sleep 60
        done
      '';
    };
  volume_creation_text =
    volume_name: volume:
    let
      size_arguments =
        if volume_size_presence volume then
          "--size ${escapeShellArg volume.size}"
        else
          "--extents 100%FREE";
    in
    ''
      if ! grep --quiet --line-regexp --fixed-strings ${escapeShellArg volume_name} \
        <<< "$volume_names"; then
        lvm lvcreate --quiet --quiet --config "$lvm_configuration" --yes \
          --name ${escapeShellArg volume_name} ${size_arguments} "$group_name"
      fi
    '';
  installation_programs =
    { group_name, volumes }:
    let
      names = attrNames volumes;
      sized_volume = name: volume_size_presence volumes.${name};
      remainder_volume = name: !(sized_volume name);
      sized_names = filter sized_volume names;
      remainder_names = filter remainder_volume names;
      ordered_names = sized_names ++ remainder_names;
      volume_creation = name: volume_creation_text name volumes.${name};
      volume_list = concatStringsSep " " (map escapeShellArg names);
      group_text = ''
        group_name=${escapeShellArg group_name}
        ${lvm_text}'';
      runtime_inputs = [
        coreutils
        gnugrep
        lvm2.bin
        signature_probe
      ];
      probe = writeShellApplication {
        name = "lvm-probe";
        runtimeInputs = runtime_inputs;
        text = ''
          ${group_text}absent_count=0
          member_devices=()
          for device in "$@"; do
            if signature-probe "$device" LVM2_member; then
              device_status=0
            else
              device_status=$?
            fi
            if [ "$device_status" -eq ${toString status.contradiction} ]; then
              exit "$device_status"
            fi
            if [ "$device_status" -eq ${toString status.absence} ]; then
              absent_count=$((absent_count + 1))
            else
              member_devices+=("$device")
            fi
          done
          if [ "$absent_count" -eq "$#" ]; then
            exit ${toString status.absence}
          fi
          probe_status=${toString status.presence}
          if [ "$absent_count" -gt 0 ]; then
            probe_status=${toString status.incompleteness}
          fi
          for device in "''${member_devices[@]}"; do
            owner=$(lvm_listing pvs vg_name "$device")
            if [ -n "$owner" ] && [ "$owner" != "$group_name" ]; then
              echo "lvm-probe: $device belongs to group $owner"
              exit ${toString status.contradiction}
            fi
          done
          volume_names=$(lvm_listing lvs vg_name,lv_name --separator /)
          stated_volume_names=(${volume_list})
          for name in "''${stated_volume_names[@]}"; do
            if ! grep --quiet --line-regexp --fixed-strings "$group_name/$name" \
              <<< "$volume_names"; then
              echo "lvm-probe: group $group_name lacks volume $name"
              probe_status=${toString status.incompleteness}
            fi
          done
          exit "$probe_status"
        '';
      };
      creation = writeShellApplication {
        name = "lvm-creation";
        runtimeInputs = runtime_inputs;
        text = ''
          ${group_text}for device in "$@"; do
            if signature-probe "$device" LVM2_member; then
              member_status=0
            else
              member_status=$?
            fi
            if [ "$member_status" -eq ${toString status.absence} ]; then
              lvm pvcreate --quiet --quiet --config "$lvm_configuration" "$device"
            elif [ "$member_status" -ne ${toString status.presence} ]; then
              echo "error: lvm-creation: $device is not empty, refused" >&2
              exit 1
            fi
          done
          group_names=$(lvm_listing vgs vg_name)
          if ! grep --quiet --line-regexp --fixed-strings "$group_name" \
            <<< "$group_names"; then
            lvm vgcreate --quiet --quiet --config "$lvm_configuration" "$group_name" "$@"
          fi
          volume_names=$(lvm_listing lvs lv_name "$group_name")
          ${concatStrings (map volume_creation ordered_names)}'';
      };
      opening = writeShellApplication {
        name = "lvm-opening";
        runtimeInputs = runtime_inputs;
        text = ''
          ${group_text}lvm vgchange --quiet --quiet --config "$lvm_configuration" --activate y \
            "$group_name"
        '';
      };
      closing = writeShellApplication {
        name = "lvm-closing";
        runtimeInputs = runtime_inputs;
        text = ''
          ${group_text}group_names=$(lvm_listing vgs vg_name)
          if grep --quiet --line-regexp --fixed-strings "$group_name" \
            <<< "$group_names"; then
            lvm vgchange --quiet --quiet --config "$lvm_configuration" --activate n "$group_name"
          fi
        '';
      };
      growth = writeShellApplication {
        name = "lvm-growth";
        runtimeInputs = runtime_inputs;
        text = ''
          ${lvm_text}for device in "$@"; do
            lvm pvresize --quiet --quiet --config "$lvm_configuration" "$device"
          done
        '';
      };
    in
    {
      probe = "${probe}/bin/lvm-probe";
      creation = "${creation}/bin/lvm-creation";
      opening = "${opening}/bin/lvm-opening";
      closing = "${closing}/bin/lvm-closing";
      growth = "${growth}/bin/lvm-growth";
    };
in
adapter {
  port = ports.system.storage.pools.partitions.subpool;
  name = "lvm";
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.hardware.devices
    ports.flavors.base.hierarchy
    ports.system.startup.bootloader
    ports.flavors.startup.init
  ];
  implementation = cymenixos.storage.implementation.partition {
    inherit (ports.system.storage.unlocking) key;
    implementation =
      {
        node,
        dependencies,
        device,
        ...
      }:
      let
        step_name = "subpool ${node.name}";
        device_predecessor =
          if device.step == null then "device_preparation" else device.step;
        activation_invocation = process.invocation "${lvm2.bin}/bin/lvm" [
          "vgchange"
          "--activate"
          "y"
          "--sysinit"
          "--config"
          "activation { udev_sync = 0 udev_rules = 0 }"
          node.name
        ];
        activation_step = process.step step_name activation_invocation {
          predecessors = [
            "modules"
            device_predecessor
          ];
        };
        volume_device = volume: _: {
          path = "/dev/mapper/${mapper_text node.name}-${mapper_text volume}";
          step = step_name;
        };
        volumes = dependencies.volumes.entries;
        grown_names = filter (name: growth_presence volumes.${name}) (
          attrNames volumes
        );
        growth = growth_program {
          group_name = node.name;
          inherit volumes;
        };
        reserve_service =
          name:
          let
            service_name = "lvm-reserve-${node.name}-${name}";
            program = reserve_program {
              volume_name = "${node.name}-${name}";
              device = "/dev/mapper/${mapper_text node.name}-${mapper_text name}";
              inherit (volumes.${name}.growth) reserve;
              growth = "${growth}/bin/lvm-volume-growth";
            };
          in
          {
            name = service_name;
            log.name = service_name;
            invocation =
              process.invocation "${program}/bin/lvm-volume-reserve-${node.name}-${name}"
                [ ];
          };
        remainder_presence = name: (volumes.${name}.size or null) == null;
        remainder_names = filter remainder_presence (attrNames volumes);
        remainder_error =
          name:
          error.mismatch.type {
            path = [
              "volumes"
              name
              "size"
            ];
            expectation = "a size, since only one volume takes the rest of the group";
            finding = "none, as on the volumes ${concatStringsSep ", " remainder_names}";
          };
        errors =
          if length remainder_names > 1 then
            map remainder_error (tail remainder_names)
          else
            [ ];
        outcome = {
          interface = {
            devices = mapAttrs volume_device volumes;
            writer = {
              program = "${writer_program node.name}/bin/lvm-writer";
              overhead = overhead_mebibytes * 1048576;
            };
            installation = installation_programs {
              group_name = node.name;
              inherit volumes;
            };
          };
          contributions =
            (
              if grown_names == [ ] then
                [ ]
              else
                [
                  (contribution ports.system.startup.bootloader {
                    growths = [ "${growth}/bin/lvm-volume-growth" ];
                  })
                  (contribution ports.flavors.startup.init {
                    services = map reserve_service grown_names;
                  })
                ]
            )
            ++ [
              (contribution ports.flavors.hardware.devices {
                rules.derivations = [ device_mapper_rules ];
              })
              (contribution ports.flavors.base.hierarchy {
                programs = [ lvm2 ];
                configuration_files = [
                  {
                    path = "/etc/lvm/lvm.conf";
                    source = "${configuration}";
                  }
                ];
              })
              (contribution ports.flavors.startup.initramfs {
                modules.start = [
                  "dm_mod"
                  "dm_snapshot"
                ];
                steps.block_device = [ activation_step ];
              })
            ];
        };
      in
      if errors == [ ] then
        outcome
      else
        cymenixos.storage.error_outcome outcome errors;
  };
}

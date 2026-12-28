{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatStringsSep
    filter
    length
    listToAttrs
    mapAttrs
    readFile
    replaceStrings
    tail
    ;
  inherit (cymenixos)
    adapter
    cost
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (structure) field;
  inherit (packages.lib) concatStrings escapeShellArg hasSuffix;
  inherit (packages)
    coreutils
    gnugrep
    device_mapper_rules
    gzip
    lvm2
    volume_driver
    writeShellApplication
    writeText
    ;
  volume_driver_image = "${volume_driver}/lib/volume-driver/volume_driver_x64.efi";
  mapper_text = replaceStrings [ "-" ] [ "--" ];
  volume_probe = writeShellApplication {
    name = "lvm-volume-probe";
    runtimeInputs = [ coreutils ];
    text = ''
      for volume_device in "$@"; do
        if [ ! -b "$volume_device" ]; then
          echo "probe: no volume at $volume_device"
          exit 1
        fi
      done
    '';
  };
  resize_helper = "${lvm2.scripts}/libexec/lvresize_fs_helper";
  configuration = writeText "lvm.conf" ''
    config {}
    global/lvresize_fs_helper_executable = ${resize_helper}
  '';
  mebibyte_bytes = 1048576;
  extent_size = structure "lvm extent size" {
    mebibytes = field type.integer { default = 4; };
  };
  extent = structure "lvm extent" {
    size = field extent_size { default.mebibytes = 4; };
  };
  extent_bytes = settings: settings.extent.size.mebibytes * mebibyte_bytes;
  writer_program =
    { group_name, settings }:
    writeShellApplication {
      name = "lvm-writer";
      runtimeInputs = [
        coreutils
        gzip
      ];
      text =
        "group_name=${escapeShellArg group_name}\n"
        + "extent_bytes=${toString (extent_bytes settings)}\n"
        + readFile ./writer.sh;
    };
  status = cymenixos.storage.installation_status;
  early_programs = packages.callPackage ./early_programs {
    inherit (cymenixos.linux) early_program;
  };
  early_layer = group_name: {
    opening = ''
      lvm vgchange --quiet --config ${lvm_configuration} --activate y \
        ${escapeShellArg group_name}
      lvm vgmknodes --quiet --config ${lvm_configuration}
    '';
    closing = ''
      lvm vgchange --quiet --config ${lvm_configuration} --activate n \
        ${escapeShellArg group_name}
    '';
    programs = [ early_programs.lvm ];
    kernel.options = [
      "MD"
      "BLK_DEV_DM"
    ];
  };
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
  extension_program = writeShellApplication {
    name = "lvm-volume-extension";
    runtimeInputs = [
      coreutils
      lvm2.bin
    ];
    text = ''
      ${lvm_text}device="$1"
      increment="$2"
      limit="''${3-}"
      group_name=$(lvm_listing lvs vg_name "$device")
      extent_bytes=$(lvm_listing vgs vg_extent_size --units b --nosuffix "$group_name")
      free_extents=$(lvm_listing vgs vg_free_count "$group_name")
      volume_bytes=$(lvm_listing lvs lv_size --units b --nosuffix "$device")
      increment_bytes=$(numfmt --from=iec "$increment")
      extents=$(((increment_bytes + extent_bytes - 1) / extent_bytes))
      if [ "$extents" -gt "$free_extents" ]; then
        extents="$free_extents"
      fi
      if [ -n "$limit" ]; then
        limit_bytes=$(numfmt --from=iec "$limit")
        limit_extents=$(((limit_bytes - volume_bytes) / extent_bytes))
        if [ "$extents" -gt "$limit_extents" ]; then
          extents="$limit_extents"
        fi
      fi
      if [ "$extents" -le 0 ]; then
        exit ${toString cymenixos.storage.growth_status.standstill}
      fi
      lvm lvextend --quiet --quiet --config "$lvm_configuration" --extents "+$extents" \
        "$device"
      lvm vgmknodes --quiet --quiet --config "$lvm_configuration"
      echo "lvm-volume-extension: $device grown by $((extents * extent_bytes / 1048576))MiB"
    '';
  };
  volume_creation_text =
    volume_name: volume:
    let
      share_presence = volume_size_presence volume && hasSuffix "%" volume.size;
      size_arguments =
        if share_presence then
          "--extents ${escapeShellArg "${volume.size}VG"}"
        else if volume_size_presence volume then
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
    {
      group_name,
      settings,
      volumes,
    }:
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
            if [ "$device_status" -eq ${toString status.vacancy} ]; then
              absent_count=$((absent_count + 1))
            else
              member_devices+=("$device")
            fi
          done
          if [ "$absent_count" -eq "$#" ]; then
            exit ${toString status.vacancy}
          fi
          probe_status=${toString status.conformity}
          if [ "$absent_count" -gt 0 ]; then
            probe_status=${toString status.incompleteness}
          fi
          for device in "''${member_devices[@]}"; do
            owner=$(lvm_listing pvs vg_name "$device")
            if [ -n "$owner" ] && [ "$owner" != "$group_name" ]; then
              echo "lvm-probe: $device belongs to group $owner"
              exit ${toString status.contradiction}
            fi
            if [ -z "$owner" ]; then
              echo "lvm-probe: $device belongs to no group"
              probe_status=${toString status.incompleteness}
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
            if [ "$member_status" -eq ${toString status.vacancy} ]; then
              lvm pvcreate --quiet --quiet --config "$lvm_configuration" "$device"
            elif [ "$member_status" -ne ${toString status.conformity} ]; then
              echo "error: lvm-creation: $device is not empty, refused" >&2
              exit 1
            fi
          done
          group_names=$(lvm_listing vgs vg_name)
          if ! grep --quiet --line-regexp --fixed-strings "$group_name" \
            <<< "$group_names"; then
            lvm vgcreate --quiet --quiet --config "$lvm_configuration" \
              --physicalextentsize ${toString settings.extent.size.mebibytes}m "$group_name" "$@"
          fi
          for device in "$@"; do
            owner=$(lvm_listing pvs vg_name "$device")
            if [ -z "$owner" ]; then
              lvm vgextend --quiet --quiet --config "$lvm_configuration" "$group_name" "$device"
              echo "lvm-creation: $device added to group $group_name"
            fi
          done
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
            echo "lvm-closing: $group_name deactivated"
          fi
        '';
      };
      free_space = writeShellApplication {
        name = "lvm-free-space";
        runtimeInputs = runtime_inputs;
        text = ''
          ${group_text}lvm_listing vgs vg_free --units b --nosuffix "$group_name"
        '';
      };
      volume_installation = name: {
        inherit name;
        value.growth = "${extension_program}/bin/lvm-volume-extension";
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
      free_space = "${free_space}/bin/lvm-free-space";
      volumes = listToAttrs (map volume_installation names);
    };
in
adapter {
  port = ports.system.storage.pools.partitions.subpool;
  name = "lvm";
  settings = structure "lvm" {
    extent = field extent {
      default.size.mebibytes = 4;
      cost = cost.installation;
    };
  };
  kernel_interfaces = [ "linux" ];
  required_realizations = [
    "root"
    "unlocking"
  ];
  realizations = [
    "devices"
    "root"
    "early"
    "unlocking"
    "probes"
  ];
  implementation = cymenixos.linux.location_devices.implementation.subpool {
    implementation =
      {
        node,
        settings,
        dependencies,
        location,
        device,
        ...
      }:
      let
        container_drivers = if device == null then null else device.firmware_drivers;
        volume_drivers =
          if container_drivers == null then
            null
          else
            container_drivers ++ [ volume_driver_image ];
        activation_invocation = process.invocation "${lvm2.bin}/bin/lvm" [
          "vgchange"
          "--activate"
          "y"
          "--sysinit"
          "--config"
          "activation { udev_sync = 0 udev_rules = 0 }"
          node.name
        ];
        activation_work = {
          inherit location;
          stage = "assembly";
          invocations = [
            (activation_invocation // { retry = cymenixos.storage.device_retry; })
          ];
        };
        container_layers = if device == null then [ ] else device.layers or [ ];
        volume_device = volume: _: {
          path = "/dev/mapper/${mapper_text node.name}-${mapper_text volume}";
          firmware_drivers = volume_drivers;
          boot_device = "lvm/${mapper_text node.name}-${mapper_text volume}";
          layers = container_layers ++ [ (early_layer node.name) ];
        };
        volumes = dependencies.volumes.entries;
        volume_check =
          name:
          let
            check_invocation = process.invocation "${coreutils}/bin/test" [
              "-e"
              (volume_device name null).path
            ];
          in
          {
            location = location ++ [ name ];
            stage = "presence";
            invocations = [
              (check_invocation // { retry = cymenixos.storage.device_retry; })
            ];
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
        growth_presence = name: (volumes.${name}.growth or null) != null;
        growth_names = filter growth_presence (attrNames volumes);
        sibling_growth_names =
          remainder_name:
          let
            sibling_presence = name: name != remainder_name;
          in
          filter sibling_presence growth_names;
        growth_error =
          remainder_name:
          let
            names = sibling_growth_names remainder_name;
          in
          error.mismatch.type {
            path = [
              "volumes"
              remainder_name
              "size"
            ];
            expectation =
              "a size, such as a share of the group like 80%, "
              + "since the volumes ${concatStringsSep ", " names} grow within the group";
            finding = "none, which takes the rest of the group and leaves them no room";
          };
        growth_conflict = name: sibling_growth_names name != [ ];
        growth_errors = map growth_error (filter growth_conflict remainder_names);
        remainder_errors =
          if length remainder_names > 1 then
            map remainder_error (tail remainder_names)
          else
            [ ];
        errors = remainder_errors ++ growth_errors;
        writer_arguments = {
          group_name = node.name;
          inherit settings;
        };
        outcome = {
          interface = {
            devices = mapAttrs volume_device volumes;
            volume_kind = "block_device";
            writer = {
              program = "${writer_program writer_arguments}/bin/lvm-writer";
              overhead = mebibyte_bytes + extent_bytes settings;
            };
            installation = installation_programs {
              group_name = node.name;
              inherit settings volumes;
            };
            realization = {
              probes = [
                {
                  probes = [
                    {
                      name = "volumes";
                      invocation = process.invocation "${volume_probe}/bin/lvm-volume-probe" (
                        map (volume: (volume_device volume null).path) (attrNames volumes)
                      );
                      expectation = "volumes of the group ${node.name} present";
                    }
                  ];
                }
              ];
              devices = [ { rules.derivations = [ device_mapper_rules ]; } ];
              root = [
                {
                  programs = [ lvm2 ];
                  configuration_files = [
                    {
                      path = "/etc/lvm/lvm.conf";
                      source = "${configuration}";
                    }
                  ];
                }
              ];
              early = [
                {
                  modules.start = [
                    "dm_mod"
                    "dm_snapshot"
                  ];
                  phases.block_device = [
                    activation_work
                  ]
                  ++ map volume_check (attrNames volumes);
                }
              ];
            };
          };
        };
      in
      if errors == [ ] then
        outcome
      else
        cymenixos.storage.error_outcome outcome errors;
  };
}

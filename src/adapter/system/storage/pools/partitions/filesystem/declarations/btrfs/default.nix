{ cymenixos }:
let
  mount_ownership = import ../ownership { inherit cymenixos; };
  mount_probe = import ../mount_probe { inherit cymenixos; };
  boot_file_system = import ../boot_file_system { inherit cymenixos; };
  identity = import ../identity { inherit cymenixos; };
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    filter
    head
    length
    lessThan
    mapAttrs
    sort
    ;
  inherit (cymenixos.packages)
    btrfs-progs
    coreutils
    e2fsprogs
    lib
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    concatStrings
    optional
    optionalString
    optionals
    ;
  uuid_option = uuid: optionalString (uuid != null) "--uuid ${uuid} ";
  uuid_argument = uuid: optionalString (uuid != null) " ${uuid}";
  inherit (cymenixos)
    cost
    error
    structure
    type
    ;
  inherit (cymenixos) process;
  inherit (structure) field;
  mount = "${util-linux}/bin/mount";
  checksum_modules = [
    "crc32c"
    "xxhash64"
    "sha256"
    "blake2b-256"
  ];
  btrfs = "${btrfs-progs}/bin/btrfs";
  subvolume = structure "subvolume" {
    mount_point = field type.text { cost = cost.reboot; };
    options = field (type.list type.text) {
      default = [ ];
      cost = cost.reboot;
    };
    lifetime =
      field
        (type.enumeration [
          "installation"
          "start"
        ])
        {
          default = "installation";
          cost = cost.reboot;
        };
  };
  target =
    mount_point:
    if mount_point == "/" then "/sysroot" else "/sysroot${mount_point}";
  subvolume_mount = subvolume_settings: {
    inherit (subvolume_settings) mount_point;
  };
  signature_probe = cymenixos.linux.signature_probe { inherit cymenixos; };
  status = cymenixos.storage.installation_status;
  top_mount_text = ''
    top=$(mktemp --directory --tmpdir btrfs-top.XXXXXX)
    mount --types btrfs --options subvolid=5 "$device" "$top"
  '';
  top_unmount_text = ''
    umount "$top"
    rmdir "$top"
  '';
  swap_file_creation = writeShellApplication {
    name = "btrfs-swap-file-creation";
    runtimeInputs = [ btrfs-progs ];
    text = ''
      btrfs filesystem mkswapfile --size "$2" "$1"
    '';
  };
  swap_file_offset = writeShellApplication {
    name = "btrfs-swap-file-offset";
    runtimeInputs = [ btrfs-progs ];
    text = ''
      btrfs inspect-internal map-swapfile --resume-offset "$1"
    '';
  };
  swap_file = {
    creation = "${swap_file_creation}/bin/btrfs-swap-file-creation";
    offset = "${swap_file_offset}/bin/btrfs-swap-file-offset";
  };
  installation_programs =
    {
      label,
      uuid,
      subvolumes,
      mount_options,
    }:
    let
      subvolume_names = attrNames subvolumes;
      subvolume_list = concatStringsSep " " subvolume_names;
      probe = writeShellApplication {
        name = "btrfs-probe";
        runtimeInputs = [
          btrfs-progs
          coreutils
          e2fsprogs
          signature_probe
          util-linux
        ];
        text = ''
          device="$1"
          if signature-probe "$device" btrfs${uuid_argument uuid}; then
            probe_status=0
          else
            probe_status=$?
          fi
          if [ "$probe_status" -eq ${toString status.contradiction} ]; then
            probed_format=$(blkid --probe --match-tag TYPE --output value "$device")
            if [ "$probed_format" = ext4 ]; then
              superblock_text=$(tune2fs -l "$device")
              block_size=""
              while IFS=: read -r key value; do
                if [ "$key" = "Block size" ]; then
                  block_size="''${value// /}"
                fi
              done <<< "$superblock_text"
              if [ "$block_size" = 4096 ]; then
                echo "btrfs-probe: $device contains ext4, which btrfs-convert converts"
                exit ${toString status.migration}
              fi
              echo "btrfs-probe: $device contains ext4 of $block_size bytes a block"
            fi
          fi
          if [ "$probe_status" -ne ${toString status.conformity} ]; then
            exit "$probe_status"
          fi
          ${top_mount_text}probe_status=${toString status.conformity}
          subvolume_names=(${subvolume_list})
          for name in "''${subvolume_names[@]}"; do
            if [ ! -d "$top/$name" ]; then
              echo "btrfs-probe: $device lacks subvolume $name"
              probe_status=${toString status.incompleteness}
            fi
          done
          ${top_unmount_text}exit "$probe_status"
        '';
      };
      creation = writeShellApplication {
        name = "btrfs-creation";
        runtimeInputs = [
          btrfs-progs
          coreutils
          signature_probe
          util-linux
        ];
        text = ''
          device="$1"
          if signature-probe "$device" btrfs; then
            probe_status=0
          else
            probe_status=$?
          fi
          if [ "$probe_status" -eq ${toString status.vacancy} ]; then
            mkfs.btrfs --quiet --label "${label}" ${uuid_option uuid}"$device"
          elif [ "$probe_status" -ne ${toString status.conformity} ]; then
            echo "error: btrfs-creation: $device is not empty, refused" >&2
            exit 1
          fi
          ${top_mount_text}subvolume_names=(${subvolume_list})
          for name in "''${subvolume_names[@]}"; do
            if [ ! -d "$top/$name" ]; then
              mkdir --parents "$(dirname "$top/$name")"
              btrfs --quiet subvolume create "$top/$name"
            fi
          done
          ${top_unmount_text}'';
      };
      mount_case =
        stated_mount:
        let
          option_text = concatStringsSep "," stated_mount.options;
        in
        ''
          ${stated_mount.mount_point})
            options="${option_text}"
            ;;
        '';
      mount_cases = concatStrings (map mount_case mount_options);
      mount = writeShellApplication {
        name = "btrfs-mount";
        runtimeInputs = [ util-linux ];
        text = ''
          device="$1"
          root="$2"
          mount_point="$3"
          case "$mount_point" in
          ${mount_cases}*)
            echo "error: btrfs-mount: no mount point $mount_point on $device" >&2
            exit 1
            ;;
          esac
          mount --mkdir --types btrfs --options "$options" "$device" "$root$mount_point"
        '';
      };
      growth = writeShellApplication {
        name = "btrfs-growth";
        runtimeInputs = [
          btrfs-progs
          coreutils
          util-linux
        ];
        text = ''
          device="$1"
          ${top_mount_text}btrfs --quiet filesystem resize max "$top"
          ${top_unmount_text}'';
      };
      shrinkage = writeShellApplication {
        name = "btrfs-shrinkage";
        runtimeInputs = [
          btrfs-progs
          coreutils
          util-linux
        ];
        text = ''
          device="$1"
          reduction="$2"
          device_bytes=$(blockdev --getsize64 "$device")
          target_bytes=$((device_bytes - reduction))
          ${top_mount_text}btrfs --quiet filesystem resize "$target_bytes" "$top"
          ${top_unmount_text}'';
      };
      identity_text = optionalString (uuid != null) ''
        probed_format=$(blkid --probe --match-tag TYPE --output value "$device")
        if [ "$probed_format" = btrfs ]; then
          if ! identity_text=$(btrfstune -f -U ${uuid} "$device" 2>&1); then
            echo "error: btrfs-conversion: $identity_text" >&2
            exit 1
          fi
          exit 0
        fi
      '';
      conversion = writeShellApplication {
        name = "btrfs-conversion";
        runtimeInputs = [
          btrfs-progs
          coreutils
          e2fsprogs
          util-linux
        ];
        text = ''
          device="$1"
          ${identity_text}if check_text=$(e2fsck -f -p "$device" 2>&1); then
            check_status=0
          else
            check_status=$?
          fi
          if [ "$check_status" -ge 4 ]; then
            echo "error: btrfs-conversion: e2fsck status $check_status on $device: $check_text" >&2
            exit 1
          fi
          if ! conversion_text=$(btrfs-convert --label "${label}" ${uuid_option uuid}\
            "$device" 2>&1); then
            echo "error: btrfs-conversion: $conversion_text" >&2
            exit 1
          fi
          ${top_mount_text}btrfs --quiet subvolume delete --commit-after "$top/ext2_saved"
          ${top_unmount_text}${creation}/bin/btrfs-creation "$device"
        '';
      };
    in
    {
      probe = "${probe}/bin/btrfs-probe";
      creation = "${creation}/bin/btrfs-creation";
      mount = "${mount}/bin/btrfs-mount";
      growth = "${growth}/bin/btrfs-growth";
      migration = "${conversion}/bin/btrfs-conversion";
      shrinkage = "${shrinkage}/bin/btrfs-shrinkage";
    };
in
{
  kernel_interfaces = [ "linux" ];
  realizations = [
    "early"
    "root"
    "boot"
    "probes"
  ];
  required_realizations = [ "root" ];
  settings = structure "btrfs" {
    uuid = field (type.option type.text) {
      default = null;
      cost = cost.installation;
    };
    subvolumes = field (type.map subvolume) {
      default = { };
      cost = cost.installation;
    };
  };
  implementation =
    {
      node,
      settings,
      device,
      entries,
      entry_path,
      ...
    }:
    let
      label = cymenixos.linux.location_devices.file_system_label {
        inherit entries entry_path;
      };
      subvolume_names = attrNames settings.subvolumes;
      subvolume_location =
        name:
        let
          inherit (settings.subvolumes.${name}) mount_point;
          mount_directory = "$directory${mount_point}";
          subvolume_directory = "$directory/${name}";
        in
        if mount_directory == subvolume_directory then
          ''
            mkdir --parents "${subvolume_directory}"
          ''
        else
          ''
            mkdir --parents "${mount_directory}"
            mv "${mount_directory}" "${subvolume_directory}"
            mkdir "${mount_directory}"
          '';
      subvolume_argument = name: "--subvol rw:${name}";
      subvolume_arguments = concatStringsSep " " (
        map subvolume_argument subvolume_names
      );
      top_location =
        name:
        let
          inherit (settings.subvolumes.${name}) mount_point;
          mount_directory = "$directory${mount_point}";
          subvolume_directory = "$top/${name}";
        in
        ''
          mkdir --parents "${mount_directory}" "$(dirname "${subvolume_directory}")"
          mv "${mount_directory}" "${subvolume_directory}"
          mkdir "${mount_directory}"
        '';
      nested_subvolume = name: !(root_subvolume name);
      nested_subvolume_names = filter nested_subvolume subvolume_names;
      nested_locations = concatStrings (map top_location nested_subvolume_names);
      root_parent = "$(dirname \"$top/${first_root_subvolume}\")";
      root_location = ''
        top="$directory.top"
        mkdir "$top"
        ${nested_locations}mkdir --parents "${root_parent}"
        mv "$directory" "$top/${first_root_subvolume}"
        mv "$top" "$directory"
      '';
      locations =
        if subvolume_root then
          root_location
        else
          concatStrings (map subvolume_location subvolume_names);
      writer = writeShellApplication {
        name = "btrfs-writer";
        runtimeInputs = [
          btrfs-progs
          coreutils
          util-linux
        ];
        text = ''
          directory="$1"
          file="$2"
          chown --recursive 0:0 "$directory"
          clone_arguments=()
          clone_probe="$file.clone"
          if clone_text=$(cp --reflink=always "$file" "$clone_probe" 2>&1); then
            clone_arguments=(--reflink)
          else
            echo "btrfs-writer: copies without reflink: $clone_text" >&2
          fi
          rm --force "$clone_probe"
          ${locations}env --unset=LD_PRELOAD --unset=FAKEROOTKEY \
            unshare --map-root-user mkfs.btrfs --quiet ${uuid_option settings.uuid}\
            "''${clone_arguments[@]}" \
            --label "${label}" --rootdir "$directory" ${subvolume_arguments} "$file"
        '';
      };
      mount_invocation =
        mount_point: options:
        let
          arguments = [
            "--mkdir"
            "--types"
            "btrfs"
            "--options"
            (concatStringsSep "," options)
            device.path
            (target mount_point)
          ];
        in
        process.invocation mount arguments
        // {
          retry = cymenixos.storage.device_retry;
        };
      subvolume_work =
        name:
        let
          inherit (settings.subvolumes.${name}) mount_point options lifetime;
          top_level = "/mnt-renewal-${name}";
          renewal_invocations = optionals (lifetime == "start") [
            (process.invocation mount [
              "--mkdir"
              "--types"
              "btrfs"
              "--options"
              "subvolid=5"
              device.path
              top_level
            ])
            (process.invocation btrfs [
              "subvolume"
              "delete"
              "--recursive"
              "--commit-after"
              "${top_level}/${name}"
            ])
            (process.invocation btrfs [
              "subvolume"
              "create"
              "${top_level}/${name}"
            ])
            (process.invocation "${util-linux}/bin/umount" [ top_level ])
          ];
          mount_options = [ "subvol=${name}" ] ++ node.options ++ options;
        in
        {
          inherit mount_point;
          invocations = renewal_invocations ++ [
            (mount_invocation mount_point mount_options)
          ];
        };
      root_subvolume = name: settings.subvolumes.${name}.mount_point == "/";
      root_subvolume_names = filter root_subvolume subvolume_names;
      subvolume_root = root_subvolume_names != [ ];
      root_file_system = node.mount_point == "/";
      top_level_mount_point = if subvolume_root then null else node.mount_point;
      top_level_options = [ "subvolid=5" ] ++ node.options;
      top_level_works = optional (top_level_mount_point != null) {
        mount_point = top_level_mount_point;
        invocations = [
          (mount_invocation top_level_mount_point top_level_options)
        ];
      };
      mount_order = left: right: lessThan left.mount_point right.mount_point;
      mount_works = sort mount_order (
        top_level_works ++ map subvolume_work subvolume_names
      );
      root_mount_presence = work: work.mount_point == "/";
      root_mount_absence = work: work.mount_point != "/";
      work_invocations = works: concatMap (work: work.invocations) works;
      early_phases = {
        root = work_invocations (filter root_mount_presence mount_works);
        mounts = work_invocations (filter root_mount_absence mount_works);
      };
      first_root_subvolume = head root_subvolume_names;
      subvolume_error =
        expectation: name:
        error.mismatch.type {
          path = [
            "adapters"
            "btrfs"
            "subvolumes"
            name
            "mount_point"
          ];
          expectation = "a mount point other than /, ${expectation}";
          finding = "/";
        };
      root_absence = "since the storage states another file system as the root";
      root_collision = "which the subvolume ${first_root_subvolume} states";
      excess_subvolume = name: name != first_root_subvolume;
      excess_names = filter excess_subvolume root_subvolume_names;
      subvolume_errors =
        if !root_file_system then
          map (subvolume_error root_absence) root_subvolume_names
        else if length root_subvolume_names > 1 then
          map (subvolume_error root_collision) excess_names
        else
          [ ];
      renewal_presence = name: settings.subvolumes.${name}.lifetime == "start";
      subvolume_mount_point = name: settings.subvolumes.${name}.mount_point;
      root_realization = {
        programs = [ btrfs-progs ];
      };
      firmware_driver = "btrfs_x64.efi";
      boot_subvolume_mount = name: {
        inherit (settings.subvolumes.${name}) mount_point;
        root = "/${name}";
      };
      boot_mounts = [
        {
          mount_point = top_level_mount_point;
          root = "";
        }
      ]
      ++ map boot_subvolume_mount subvolume_names;
      top_level_mounts = optional (top_level_mount_point != null) {
        mount_point = top_level_mount_point;
        options = top_level_options;
      };
      subvolume_installation_mount = name: {
        inherit (settings.subvolumes.${name}) mount_point;
        options = [
          "subvol=${name}"
        ]
        ++ node.options
        ++ settings.subvolumes.${name}.options;
      };
      installation = installation_programs {
        inherit label;
        inherit (settings) uuid subvolumes;
        mount_options =
          top_level_mounts ++ map subvolume_installation_mount subvolume_names;
      };
    in
    {
      errors =
        subvolume_errors
        ++ identity.errors {
          adapter_name = "btrfs";
          name = "uuid";
          value = settings.uuid;
        };
      interface = {
        format = "btrfs";
        device = device.path;
        mount_point = top_level_mount_point;
        mount_stage = "initramfs";
        subvolumes = mapAttrs (_: subvolume_mount) settings.subvolumes;
        renewed_mount_points = map subvolume_mount_point (
          filter renewal_presence subvolume_names
        );
        writer = "${writer}/bin/btrfs-writer";
        inherit installation swap_file;
        realization = {
          root = [ root_realization ] ++ mount_ownership node;
          probes = mount_probe {
            format = "btrfs";
            inherit (node) mount_point;
            owner = node.owner or null;
          };
          early = [
            {
              modules.start = checksum_modules ++ [ "btrfs" ];
              phases = early_phases;
              mount_points = map (work: work.mount_point) mount_works;
            }
          ];
          boot = boot_file_system {
            image_name = firmware_driver;
            inherit device entries;
            mount_stage = "initramfs";
            identity = identity.boot_identity settings.uuid;
            mounts = boot_mounts;
          };
        };
      };
    };
}

{ cymenixos }:
let
  mount_ownership = import ../ownership { inherit cymenixos; };
  mount_probe = import ../mount_probe { inherit cymenixos; };
  boot_file_system = import ../boot_file_system { inherit cymenixos; };
  identity = import ../identity { inherit cymenixos; };
  inherit (builtins) concatStringsSep;
  inherit (cymenixos.packages)
    coreutils
    e2fsprogs
    gnugrep
    lib
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    escapeShellArg
    optional
    optionalString
    optionals
    ;
  inherit (cymenixos)
    cost
    process
    structure
    type
    ;
  inherit (structure) field;
  uuid_option = uuid: optionalString (uuid != null) "-U ${uuid} ";
  uuid_argument = uuid: optionalString (uuid != null) " ${uuid}";
  retry = cymenixos.storage.device_retry;
  mount = "${util-linux}/bin/mount";
  signature_probe = cymenixos.linux.signature_probe { inherit cymenixos; };
  creation_guard = cymenixos.linux.creation_guard { inherit cymenixos; };
  probe_program =
    uuid:
    writeShellApplication {
      name = "ext4-probe";
      runtimeInputs = [ signature_probe ];
      text = ''
        signature-probe "$1" ext4${uuid_argument uuid}
      '';
    };
  identity_program =
    uuid:
    writeShellApplication {
      name = "ext4-identity";
      runtimeInputs = [ e2fsprogs ];
      text = ''
        device="$1"
        if check_text=$(e2fsck -f -p "$device" 2>&1); then
          check_status=0
        else
          check_status=$?
        fi
        if [ "$check_status" -ge 4 ]; then
          echo "error: ext4-identity: e2fsck status $check_status on $device: $check_text" >&2
          exit 1
        fi
        if ! identity_text=$(tune2fs -U ${uuid} "$device" 2>&1); then
          echo "error: ext4-identity: $identity_text" >&2
          exit 1
        fi
      '';
    };
  creation_program =
    { label, uuid }:
    writeShellApplication {
      name = "ext4-creation";
      runtimeInputs = [
        e2fsprogs
        signature_probe
      ];
      text = ''
        device="$1"
        ${
          creation_guard {
            program_name = "ext4-creation";
            format = "ext4";
          }
        }mke2fs -q -t ext4 -b 4096 -L "${label}" ${uuid_option uuid}"$device"
      '';
    };
  growth_program = writeShellApplication {
    name = "ext4-growth";
    runtimeInputs = [
      e2fsprogs
      gnugrep
      util-linux
    ];
    text = ''
      device="$1"
      if ! findmnt --source "$device" --noheadings --output TARGET |
        grep --quiet .; then
        if check_text=$(e2fsck -f -p "$device" 2>&1); then
          check_status=0
        else
          check_status=$?
        fi
        if [ "$check_status" -ge 4 ]; then
          echo "error: ext4-growth: e2fsck status $check_status on $device: $check_text" >&2
          exit 1
        fi
      fi
      resize2fs "$device"
    '';
  };
  shrinkage_program = writeShellApplication {
    name = "ext4-shrinkage";
    runtimeInputs = [
      e2fsprogs
      util-linux
    ];
    text = ''
      device="$1"
      reduction="$2"
      device_bytes=$(blockdev --getsize64 "$device")
      target_kibibytes=$(((device_bytes - reduction) / 1024))
      if check_text=$(e2fsck -f -p "$device" 2>&1); then
        check_status=0
      else
        check_status=$?
      fi
      if [ "$check_status" -ge 4 ]; then
        echo "error: ext4-shrinkage: e2fsck status $check_status on $device: $check_text" >&2
        exit 1
      fi
      target_size="$target_kibibytes"K
      if ! shrinkage_text=$(resize2fs "$device" "$target_size" 2>&1); then
        echo "error: ext4-shrinkage: $shrinkage_text" >&2
        exit 1
      fi
    '';
  };
  mount_program =
    options:
    let
      option_list = concatStringsSep "," options;
      option_text = optionalString (options != [ ]) "--options ${option_list} ";
    in
    writeShellApplication {
      name = "ext4-mount";
      runtimeInputs = [ util-linux ];
      text = ''
        device="$1"
        root="$2"
        mount_point="$3"
        mount --mkdir --types ext4 ${option_text}"$device" "$root$mount_point"
      '';
    };
  writer_program =
    { label, uuid }:
    writeShellApplication {
      name = "ext4-writer";
      runtimeInputs = [
        coreutils
        e2fsprogs
      ];
      text = ''
        directory="$1"
        file="$2"
        chown --recursive 0:0 "$directory"
        mke2fs -q -t ext4 -b 4096 -d "$directory" -L "${label}" ${uuid_option uuid}"$file"
      '';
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
  settings = structure "ext4" {
    uuid = field (type.option type.text) {
      default = null;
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
      inherit (node) mount_point options;
      label = cymenixos.linux.location_devices.file_system_label {
        inherit entries entry_path;
      };
      inherit (settings) uuid;
      naming = { inherit label uuid; };
      writer = writer_program naming;
      identity_errors = identity.errors {
        adapter_name = "ext4";
        name = "uuid";
        value = uuid;
      };
      option_arguments = optionals (options != [ ]) [
        "--options"
        (concatStringsSep "," options)
      ];
      root_arguments = [
        "--types"
        "ext4"
      ]
      ++ option_arguments
      ++ [
        device.path
        "/sysroot"
      ];
      root_invocation = process.invocation mount root_arguments;

      mount_arguments = [
        "--mkdir"
        "--types"
        "ext4"
      ]
      ++ option_arguments
      ++ [
        device.path
        mount_point
      ];
      mount_invocation = process.invocation mount mount_arguments;
      root_realization = {
        modules.start = [ "ext4" ];
        phases.root = [ (root_invocation // { inherit retry; }) ];
      };
      mount_realization = {
        mounts = [
          {
            inherit mount_point;
            invocations = [ (mount_invocation // { inherit retry; }) ];
          }
        ];
      };
      root_presence = mount_point == "/";
      mount_presence = mount_point != null && !root_presence;
      firmware_driver = "ext2_x64.efi";
      realization = {
        early =
          optional root_presence root_realization
          ++ optional mount_presence { mount_points = [ mount_point ]; };
        root = optional mount_presence mount_realization ++ mount_ownership node;
        probes = mount_probe {
          format = "ext4";
          inherit (node) mount_point;
          owner = node.owner or null;
        };
        boot = boot_file_system {
          image_name = firmware_driver;
          inherit device entries;
          identity = identity.boot_identity uuid;
          early_mount = {
            opening = ''
              mount -o ro ${escapeShellArg device.path} "$1"
            '';
            closing = ''
              umount "$1"
            '';
            kernel.options = [ "EXT4_FS" ];
          };
          mounts = [
            {
              inherit mount_point;
              root = "";
            }
          ];
        };
      };
      interface = {
        format = "ext4";
        device = device.path;
        inherit mount_point;
        mount_stage = if root_presence then "initramfs" else "start";
        subvolumes = { };
        writer = "${writer}/bin/ext4-writer";
        installation = {
          probe = "${probe_program uuid}/bin/ext4-probe";
          creation = "${creation_program naming}/bin/ext4-creation";
          migration =
            if uuid == null then null else "${identity_program uuid}/bin/ext4-identity";
          mount = "${mount_program options}/bin/ext4-mount";
          growth = "${growth_program}/bin/ext4-growth";
          shrinkage = "${shrinkage_program}/bin/ext4-shrinkage";
        };
      };
    in
    if identity_errors == [ ] then
      {
        interface = interface // {
          inherit realization;
        };
      }
    else
      {
        errors = identity_errors;
        interface = interface // {
          realization = { };
        };
      };
}

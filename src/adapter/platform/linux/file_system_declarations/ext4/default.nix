{ cymenixos }:
let
  mount_ownership = import ../ownership { inherit cymenixos; };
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
  inherit (lib) optional optionalString optionals;
  inherit (cymenixos)
    contribution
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
  receivers = [
    cymenixos.ports.flavors.startup.initramfs
    cymenixos.ports.flavors.base.hierarchy
    cymenixos.ports.system.startup.bootloader
  ];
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
      label = cymenixos.storage.file_system_label { inherit entries entry_path; };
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
      device_predecessors = optional (device.step != null) device.step;
      root_arguments = [
        "--types"
        "ext4"
      ]
      ++ option_arguments
      ++ [
        device.path
        "/mnt-root"
      ];
      root_invocation = process.invocation mount root_arguments;
      root_step = process.step "root" root_invocation {
        predecessors = [ "resumption" ] ++ device_predecessors;
        inherit retry;
      };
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
      mount_step = process.step "mount ${mount_point}" mount_invocation {
        predecessors = [ "activation" ];
        inherit retry;
      };
      root_contribution = contribution cymenixos.ports.flavors.startup.initramfs {
        modules.start = [ "ext4" ];
        steps.root = [ root_step ];
      };
      mount_contribution = contribution cymenixos.ports.flavors.base.hierarchy {
        steps.start = [ mount_step ];
      };
      root_presence = mount_point == "/";
      mount_presence = mount_point != null && !root_presence;
      firmware_driver = "ext2_x64.efi";
      contributions =
        optional root_presence root_contribution
        ++ optional mount_presence mount_contribution
        ++ mount_ownership node
        ++ boot_file_system {
          image_name = firmware_driver;
          inherit device entries;
          identity = identity.boot_identity uuid;
          mounts = [
            {
              inherit mount_point;
              root = "";
            }
          ];
        };
    in
    {
      interface = {
        format = "ext4";
        device = device.path;
        inherit mount_point;
        mount_plan = if root_presence then "initramfs" else "start";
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
    }
    // (
      if identity_errors == [ ] then
        { inherit contributions; }
      else
        {
          errors = identity_errors;
          contributions = [ ];
        }
    );
}

{ cymenixos }:
let
  mount_ownership = import ../ownership { inherit cymenixos; };
  boot_file_system = import ../boot_file_system { inherit cymenixos; };
  inherit (builtins) concatStringsSep substring;
  inherit (cymenixos.packages)
    coreutils
    dosfstools
    fatresize
    lib
    mtools
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    optional
    optionalString
    optionals
    toUpper
    ;
  inherit (cymenixos) contribution error process;
  retry = cymenixos.storage.device_retry;
  mount = "${util-linux}/bin/mount";
  modules = [
    "vfat"
    "nls_cp437"
    "nls_iso8859_1"
  ];
  signature_probe = cymenixos.linux.signature_probe { inherit cymenixos; };
  creation_guard = cymenixos.linux.creation_guard { inherit cymenixos; };
  file_system_label = name: substring 0 11 (toUpper name);
  probe_program = writeShellApplication {
    name = "vfat-probe";
    runtimeInputs = [ signature_probe ];
    text = ''
      signature-probe "$1" vfat
    '';
  };
  creation_program =
    label:
    writeShellApplication {
      name = "vfat-creation";
      runtimeInputs = [
        dosfstools
        signature_probe
      ];
      text = ''
        device="$1"
        ${
          creation_guard {
            program_name = "vfat-creation";
            format = "vfat";
          }
        }if ! creation_text=$(mkfs.vfat -F 32 -n "${label}" "$device" 2>&1); then
          echo "error: vfat-creation: $creation_text" >&2
          exit 1
        fi
      '';
    };
  growth_program = writeShellApplication {
    name = "vfat-growth";
    runtimeInputs = [
      fatresize
      util-linux
    ];
    text = ''
      device="$1"
      targets=()
      options=""
      if target_text=$(findmnt --noheadings --list --output TARGET --source "$device"); then
        while IFS= read -r target; do
          targets+=("$target")
        done <<< "$target_text"
        options=$(findmnt --noheadings --first-only --output OPTIONS --source "$device")
      fi
      for target in "''${targets[@]}"; do
        umount "$target"
      done
      device_kibibytes=$(($(blockdev --getsize64 "$device") / 1024))
      fatresize --quiet --force-yes --partition 1 --size "$((device_kibibytes - 1024))ki" \
        "$device"
      for target in "''${targets[@]}"; do
        mount --types vfat --options "$options" "$device" "$target"
      done
    '';
  };
  mount_program =
    options:
    let
      option_list = concatStringsSep "," options;
      option_text = optionalString (options != [ ]) "--options ${option_list} ";
    in
    writeShellApplication {
      name = "vfat-mount";
      runtimeInputs = [ util-linux ];
      text = ''
        device="$1"
        root="$2"
        mount_point="$3"
        mount --mkdir --types vfat ${option_text}"$device" "$root$mount_point"
      '';
    };
  writer_program =
    label:
    writeShellApplication {
      name = "vfat-writer";
      runtimeInputs = [
        coreutils
        dosfstools
        mtools
      ];
      text = ''
        directory="$1"
        file="$2"
        if ! creation_text=$(mkfs.vfat -F 32 -n "${label}" "$file" 2>&1); then
          echo "error: vfat-writer: $creation_text" >&2
          exit 1
        fi
        shopt -s nullglob dotglob
        entries=("$directory"/*)
        if [ "''${#entries[@]}" -gt 0 ]; then
          mcopy -s -p -m -i "$file" "''${entries[@]}" ::/
        fi
      '';
    };
  root_error = error.mismatch.type {
    path = [ "mount_point" ];
    expectation = "a mount point other than /, since vfat contains no root";
    finding = "/";
  };
in
{
  receivers = [
    cymenixos.ports.flavors.startup.initramfs
    cymenixos.ports.flavors.base.hierarchy
    cymenixos.ports.system.startup.bootloader
  ];
  implementation =
    {
      node,
      device,
      entries,
      entry_path,
      ...
    }:
    let
      inherit (node) mount_point options;
      label = file_system_label (
        cymenixos.storage.file_system_label { inherit entries entry_path; }
      );
      writer = writer_program label;
      option_arguments = optionals (options != [ ]) [
        "--options"
        (concatStringsSep "," options)
      ];
      mount_arguments = [
        "--mkdir"
        "--types"
        "vfat"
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
      module_contribution = contribution cymenixos.ports.flavors.startup.initramfs {
        modules.start = modules;
      };
      mount_contribution = contribution cymenixos.ports.flavors.base.hierarchy {
        steps.start = [ mount_step ];
      };
      root_presence = mount_point == "/";
      mount_presence = mount_point != null && !root_presence;
      firmware_driver = null;
      outcome = {
        interface = {
          format = "vfat";
          device = device.path;
          inherit mount_point;
          subvolumes = { };
          writer = "${writer}/bin/vfat-writer";
          installation = {
            probe = "${probe_program}/bin/vfat-probe";
            creation = "${creation_program label}/bin/vfat-creation";
            mount = "${mount_program options}/bin/vfat-mount";
            growth = "${growth_program}/bin/vfat-growth";
          };
        };
        contributions =
          optional mount_presence module_contribution
          ++ optional mount_presence mount_contribution
          ++ mount_ownership node
          ++ boot_file_system {
            image_name = firmware_driver;
            inherit device entries;
            mounts = [
              {
                inherit mount_point;
                root = "";
              }
            ];
          };
      };
    in
    if root_presence then
      outcome
      // {
        errors = [ root_error ];
        contributions = [ ];
      }
    else
      outcome;
}

{ cymenixos }:
let
  mount_ownership = import ../ownership { inherit cymenixos; };
  mount_probe = import ../mount_probe { inherit cymenixos; };
  boot_file_system = import ../boot_file_system { inherit cymenixos; };
  identity = import ../identity { inherit cymenixos; };
  inherit (builtins) concatStringsSep replaceStrings substring;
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
  inherit (cymenixos)
    cost
    error
    process
    structure
    type
    ;
  inherit (structure) field;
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
  identifier_digits =
    volume_identifier: replaceStrings [ "-" ] [ "" ] volume_identifier;
  identifier_option =
    volume_identifier:
    optionalString (
      volume_identifier != null
    ) "-i ${identifier_digits volume_identifier} ";
  format_arguments =
    { label, volume_identifier }:
    "-F 32 -n \"${label}\" ${identifier_option volume_identifier}";
  identifier_argument =
    volume_identifier:
    optionalString (volume_identifier != null) " ${volume_identifier}";
  probe_program =
    volume_identifier:
    writeShellApplication {
      name = "vfat-probe";
      runtimeInputs = [ signature_probe ];
      text = ''
        signature-probe "$1" vfat${identifier_argument volume_identifier}
      '';
    };
  identity_program =
    { label, volume_identifier }:
    writeShellApplication {
      name = "vfat-identity";
      runtimeInputs = [ mtools ];
      text = ''
        device="$1"
        if ! identity_text=$(mlabel -i "$device" -N ${identifier_digits volume_identifier} \
          "::${label}" 2>&1); then
          echo "error: vfat-identity: $identity_text" >&2
          exit 1
        fi
      '';
    };
  creation_program =
    naming:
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
        }if ! creation_text=$(mkfs.vfat ${format_arguments naming}"$device" 2>&1); then
          echo "error: vfat-creation: $creation_text" >&2
          exit 1
        fi
      '';
    };
  repair_program = import ./repair {
    inherit dosfstools util-linux writeShellApplication;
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
    naming:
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
        if ! creation_text=$(mkfs.vfat ${format_arguments naming}"$file" 2>&1); then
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
  kernel_interfaces = [ "linux" ];
  realizations = [
    "early"
    "root"
    "boot"
    "probes"
  ];
  required_realizations = [ "root" ];
  settings = structure "vfat" {
    volume_identifier = field (type.option type.text) {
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
      label = file_system_label (
        cymenixos.linux.location_devices.file_system_label {
          inherit entries entry_path;
        }
      );
      inherit (settings) volume_identifier;
      identity_presence = volume_identifier != null;
      naming = { inherit label volume_identifier; };
      writer = writer_program naming;
      identity_errors = identity.errors {
        adapter_name = "vfat";
        name = "volume_identifier";
        value = volume_identifier;
      };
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
      repair_invocation = process.invocation "${repair_program}/bin/vfat-repair" [
        device.path
      ];
      retried_invocation = invocation: invocation // { inherit retry; };

      module_realization = {
        modules.start = modules;
      };
      mount_realization = {
        mounts = [
          {
            inherit mount_point;
            invocations = map retried_invocation [
              repair_invocation
              mount_invocation
            ];
          }
        ];
      };
      root_presence = mount_point == "/";
      mount_presence = mount_point != null && !root_presence;
      firmware_driver = null;
      outcome = {
        interface = {
          format = "vfat";
          device = device.path;
          inherit mount_point;
          mount_stage = "start";
          subvolumes = { };
          writer = "${writer}/bin/vfat-writer";
          installation = {
            probe = "${probe_program volume_identifier}/bin/vfat-probe";
            creation = "${creation_program naming}/bin/vfat-creation";
            mount = "${mount_program options}/bin/vfat-mount";
            growth = "${growth_program}/bin/vfat-growth";
            migration =
              if identity_presence then
                "${identity_program naming}/bin/vfat-identity"
              else
                null;
          };
          realization = {
            early = optional mount_presence (
              module_realization // { mount_points = [ mount_point ]; }
            );
            root = optional mount_presence mount_realization ++ mount_ownership node;
            probes = mount_probe {
              format = "vfat";
              inherit mount_point;
              owner = node.owner or null;
            };
            boot = boot_file_system {
              image_name = firmware_driver;
              inherit device entries;
              identity = identity.boot_identity volume_identifier;
              mounts = [
                {
                  inherit mount_point;
                  root = "";
                }
              ];
            };
          };
        };
      };
    in
    if root_presence || identity_errors != [ ] then
      {
        errors = optional root_presence root_error ++ identity_errors;
        interface = outcome.interface // {
          realization = { };
        };
      }
    else
      outcome;
}

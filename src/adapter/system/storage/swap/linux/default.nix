{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    process
    ;
  inherit (packages)
    btrfs-progs
    coreutils
    e2fsprogs
    gawk
    lib
    runtimeShellPackage
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    escapeShellArg
    optional
    optionalString
    optionals
    ;
  status = cymenixos.storage.installation_status;
  location_file = "/var/lib/swap/resumption";
  early_location_file = "/swap/resumption";
  location_program = writeShellApplication {
    name = "swap-location";
    runtimeInputs = [
      util-linux
      btrfs-progs
      e2fsprogs
      coreutils
      gawk
    ];
    text = ''
      swap_file="$1"
      location_file="$2"
      if [ ! -e "$swap_file" ]; then
        exit 0
      fi
      identifier="$(findmnt --noheadings --output UUID --target "$swap_file")"
      file_system_format="$(findmnt --noheadings --output FSTYPE \
        --target "$swap_file")"
      if [ "$file_system_format" = "btrfs" ]; then
        offset="$(btrfs inspect-internal map-swapfile --resume-offset \
          "$swap_file")"
      else
        offset="$(filefrag -v "$swap_file" |
          awk '$1 == "0:" { sub(/[.][.]$/, "", $4); print $4 }')"
      fi
      if [ -z "$identifier" ]; then
        echo "error: swap-location: no uuid for $swap_file" >&2
        exit 1
      fi
      if [ -z "$offset" ]; then
        echo "error: swap-location: no first extent in $swap_file" >&2
        exit 1
      fi
      install --directory --mode=0700 "$(dirname "$location_file")"
      printf '%s\n%s\n' "$identifier" "$offset" > "$location_file.draft"
      mv --force "$location_file.draft" "$location_file"
    '';
  };
  file_program = writeShellApplication {
    name = "swap-file";
    runtimeInputs = [
      util-linux
      btrfs-progs
      coreutils
    ];
    text = ''
      swap_file="$1"
      size="$2"
      if [ ! -e "$swap_file" ]; then
        directory="$(dirname "$swap_file")"
        install --directory "$directory"
        file_system_format="$(findmnt --noheadings --output FSTYPE \
          --target "$directory")"
        if [ "$file_system_format" = "btrfs" ]; then
          btrfs filesystem mkswapfile --size "$size" "$swap_file"
        else
          fallocate --length "$size" "$swap_file"
          chmod 0600 "$swap_file"
          mkswap "$swap_file"
        fi
      fi
    '';
  };
  resumption_program = writeShellApplication {
    name = "swap-resumption";
    runtimeInputs = [
      coreutils
      util-linux
    ];
    text = ''
      location_file="$1"
      if [ -e "$location_file" ]; then
        {
          IFS= read -r identifier
          IFS= read -r offset
        } < "$location_file"
        if ! device="$(blkid --uuid "$identifier")"; then
          echo "error: swap-resumption: no device with uuid $identifier" >&2
          exit 1
        fi
        device_identity="$(stat --dereference --format '%t %T' "$device")"
        read -r major minor <<< "$device_identity"
        printf '%s' "$offset" > /sys/power/resume_offset
        printf '%d:%d' "0x$major" "0x$minor" > /sys/power/resume
      fi
    '';
  };
in
adapter {
  port = ports.system.storage.swap;
  name = "linux";
  receivers = [
    ports.flavors.base.hierarchy
    ports.flavors.startup.initramfs
    ports.system.startup.bootloader
  ];
  implementation =
    { node, ... }:
    let
      inherit (node.file) path size;
      size_presence = size != null;
      file_step =
        process.step "swap ${path} file"
          (process.invocation "${file_program}/bin/swap-file" [
            path
            size
          ])
          {
            predecessors = [ "activation" ];
          };
      file_steps = optional size_presence file_step;
      swap_step =
        process.step "swap ${path}"
          (process.invocation "${util-linux}/bin/swapon" [ path ])
          {
            predecessors = [ "activation" ] ++ optional size_presence file_step.name;
          };
      location_step =
        process.step "resumption ${path} location"
          (process.invocation "${location_program}/bin/swap-location" [
            path
            location_file
          ])
          {
            predecessors = [ "runtime" ];
          };
      resumption_step =
        process.step "resumption ${path}"
          (process.invocation "${resumption_program}/bin/swap-resumption" [
            early_location_file
          ])
          {
            predecessors = [ "block_devices" ];
          };
      resumption_presence = node.resumption == "attempt";
      resumption_contributions = [
        (contribution ports.flavors.base.hierarchy {
          steps.preparation = [ location_step ];
        })
        (contribution ports.system.startup.bootloader {
          early_files = [
            {
              path = early_location_file;
              source = location_file;
            }
          ];
        })
        (contribution ports.flavors.startup.initramfs {
          steps.resumption = [ resumption_step ];
          contents = [ "${runtimeShellPackage}" ];
        })
      ];
      file_probe_text = optionalString size_presence ''
        if [ ! -e "$root"${escapeShellArg path} ]; then
          exit ${toString status.absence}
        fi
      '';
      location_probe_text = optionalString resumption_presence ''
        if [ -e "$root"${escapeShellArg path} ] &&
          [ ! -e "$root"${escapeShellArg location_file} ]; then
          exit ${toString status.absence}
        fi
      '';
      installation_probe = writeShellApplication {
        name = "swap-probe";
        runtimeInputs = [ coreutils ];
        text = ''
          root="$1"
          ${file_probe_text}${location_probe_text}'';
      };
      file_creation_text = optionalString size_presence ''
        swap-file "$root"${escapeShellArg path} ${escapeShellArg size}
      '';
      location_creation_text = optionalString resumption_presence ''
        swap-location "$root"${escapeShellArg path} "$root"${escapeShellArg location_file}
      '';
      installation_creation = writeShellApplication {
        name = "swap-creation";
        runtimeInputs = [
          file_program
          location_program
        ];
        text = ''
          root="$1"
          ${file_creation_text}${location_creation_text}'';
      };
      installation = {
        probe = "${installation_probe}/bin/swap-probe";
        creation = "${installation_creation}/bin/swap-creation";
      };
      installation_presence = size_presence || resumption_presence;
    in
    {
      interface.installation = if installation_presence then installation else null;
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          steps.start = file_steps ++ [ swap_step ];
        })
      ]
      ++ optionals resumption_presence resumption_contributions;
    };
}

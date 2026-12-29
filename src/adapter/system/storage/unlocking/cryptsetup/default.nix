{ cymenixos, ... }:
let
  inherit (cymenixos.linux.structures) channels;
  inherit (cymenixos.linux) field_values;
  inherit (builtins)
    all
    attrNames
    attrValues
    concatMap
    concatStringsSep
    elemAt
    filter
    foldl'
    genList
    hasAttr
    head
    length
    listToAttrs
    replaceStrings
    tail
    ;
  inherit (cymenixos)
    adapter
    authentication
    cost
    error
    packages
    ports
    process
    structure
    type
    ;
  inherit (packages)
    busybox
    coreutils
    cryptsetup
    device_mapper_rules
    gnugrep
    keyutils
    lib
    util-linux
    writeShellApplication
    writeText
    ;
  inherit (lib)
    concatMapStrings
    concatStrings
    escapeShellArg
    optional
    optionalString
    unique
    ;
  inherit (cymenixos.storage) error_outcome;
  inherit (cymenixos.linux) invocation_program;
  inherit (structure) field;
  cryptsetup_program = "${cryptsetup.bin}/bin/cryptsetup";
  device_mapper_environment = {
    DM_DISABLE_UDEV = "1";
  };
  key_default = {
    size = 512;
    derivation = "argon2id";
  };
  format_default = {
    version = "luks2";
    cipher = "aes-xts-plain64";
    hash = "sha512";
    key = key_default;
    identifier = null;
  };
  installation_field =
    field_type: default:
    field field_type {
      inherit default;
      cost = cost.installation;
    };
  key = structure "key" {
    size = installation_field type.integer key_default.size;
    derivation = installation_field (type.enumeration [
      "argon2id"
      "argon2i"
      "pbkdf2"
    ]) key_default.derivation;
  };
  format = structure "format" {
    version = installation_field (type.enumeration [
      "luks1"
      "luks2"
    ]) format_default.version;
    cipher = installation_field type.text format_default.cipher;
    hash = installation_field type.text format_default.hash;
    key = installation_field key key_default;
    identifier = installation_field (type.option type.text) format_default.identifier;
  };
  factor_arguments = {
    file = factor_key: [
      "--key-file"
      factor_key.path
    ];
    console = _: [ ];
  };
  retry = cymenixos.storage.device_retry;
  copy_presence = import ./copy_presence {
    inherit coreutils retry writeShellApplication;
    inherit (process) seconds_text;
    inherit (invocation_program) omission_file;
  };
  unlocking_pipe = "/run/cymenixos/unlocking";
  keyring_prefix = "cymenixos:sealed:";
  unlocking_key = "/run/cymenixos/unlocking.key";
  volume_directory = "/run/cymenixos/volume";
  sealing_directory = "/run/cymenixos/sealing";
  volume_key = "/run/cymenixos/volume.key";
  key_retention = ''
    (umask 0277; printf '%s' "$phrase" > ${unlocking_key})
  '';
  keyctl = "${keyutils}/bin/keyctl";
  unlocking_challenge = "/run/cymenixos/unlocking.challenge";
  early_challenge = "/run/unlocker.challenge";
  early_programs = packages.callPackage ./early_programs {
    inherit (cymenixos.linux) early_program;
  };
  early_options = [
    "MD"
    "BLK_DEV_DM"
    "DM_CRYPT"
    "CRYPTO_AES"
    "CRYPTO_CBC"
    "CRYPTO_ECB"
    "CRYPTO_HMAC"
    "CRYPTO_SHA256"
    "CRYPTO_SHA512"
    "CRYPTO_USER_API_HASH"
    "CRYPTO_USER_API_SKCIPHER"
    "CRYPTO_XTS"
  ];
  card_assertions = stated_key: map (card: card.assertion) stated_key.cards;
  challenge_text =
    stated_key:
    concatMapStrings (assertion: assertion.challenge) (card_assertions stated_key);
  firmware_text =
    firmware:
    optionalString (firmware != null) ''
      firmware_measurement() (
        ${firmware.key.measurement})
      if ! firmware_digest=$(firmware_measurement ${escapeShellArg firmware.key.source} \
        2> /dev/console); then
        firmware_digest=""
      fi
    '';
  publication_text =
    {
      stated_key,
      challenge_file,
    }:
    let
      challenge = "printf '%s' ${escapeShellArg (challenge_text stated_key)}";
      firmware_words = ''
        while read -r challenge_line; do
          printf '%s firmware:%s\n' "$challenge_line" "$firmware_digest"
        done'';
      publication =
        if (stated_key.firmware or null) == null then
          challenge
        else
          "${challenge} | ${firmware_words}";
    in
    ''
      ${publication} > ${challenge_file}.part
      mv ${challenge_file}.part ${challenge_file}
    '';
  derivation_text =
    {
      stated_key,
      challenge_file,
      subject,
    }:
    let
      firmware = stated_key.firmware or null;
      key_text =
        card_secret:
        if firmware == null then
          ''printf '%s\n%s' "$1" "${card_secret}"''
        else
          ''printf '%s\n%s\n%s' "$1" "${card_secret}" "$firmware_digest"'';
      assertion_texts = unique (
        map (assertion: assertion.text) (card_assertions stated_key)
      );
    in
    firmware_text firmware
    + publication_text { inherit stated_key challenge_file; }
    + concatStrings assertion_texts
    + ''
      card_keys() {
        ${
          optionalString (firmware != null) ''
            if [ -z "$firmware_digest" ]; then
              return 1
            fi
          ''
        }card_secrets ${challenge_file} ${escapeShellArg subject} |
          while read -r secret sealing_secret; do
            unlocking_key=$(${key_text "$secret"} | sha256sum | cut -d " " -f 1)
            if [ -z "$sealing_secret" ]; then
              printf '%s\n' "$unlocking_key"
              continue
            fi
            fingerprint=$(printf '%s' "$secret" | sha256sum | cut -c 1-16)
            sealing_key=$(${key_text "$sealing_secret"} | sha256sum | cut -d " " -f 1)
            printf '%s:%s:%s\n' "$unlocking_key" "$fingerprint" "$sealing_key"
          done
      }
    '';
  conjunction_factors =
    stated_key:
    stated_key.cards ++ optional (stated_key.firmware != null) stated_key.firmware;
  early_opening =
    stated_key:
    let
      factors = conjunction_factors stated_key;
      factor_options = concatMap (factor: factor.kernel.options or [ ]) factors;
      assertion_programs = concatMap (assertion: assertion.programs) (
        card_assertions stated_key
      );
    in
    {
      text =
        derivation_text {
          inherit stated_key;
          challenge_file = early_challenge;
          subject = "the disk";
        }
        + ''
          luks_devices() {
            for block in /sys/class/block/*; do
              device="/dev/''${block##*/}"
              if [ ! -b "$device" ]; then
                continue
              fi
              probe_status=0
              probe_error=$(cryptsetup isLuks "$device" 2>&1) || probe_status=$?
              case "$probe_status" in
              0) echo "$device" ;;
              1) ;;
              *) printf 'error: unlocker: %s: %s\n' "$device" "$probe_error" >&2 ;;
              esac
            done
          }
          open_devices() {
            candidate="$1"
            key_directory="$2${volume_directory}"
            opened=1
            index=0
            mkdir -p "$key_directory"
            for device in $(luks_devices); do
              index=$((index + 1))
              identifier=$(cryptsetup luksUUID "$device")
              volume_key="$key_directory/$identifier.key"
              dump_status=0
              dump_error=$(printf '%s' "$candidate" |
                (umask 0277; cryptsetup luksDump --dump-volume-key --batch-mode \
                  --volume-key-file "$volume_key" --key-file=- "$device" 2>&1 > /dev/null)) ||
                dump_status=$?
              case "$dump_status" in
              0)
                if cryptsetup open --volume-key-file "$volume_key" --disable-keyring \
                  "$device" "unlocker$index"; then
                  opened=0
                else
                  rm -f "$volume_key"
                fi
                ;;
              2) rm -f "$volume_key" ;;
              *)
                printf 'error: unlocker: %s: %s\n' "$device" "$dump_error" >&2
                rm -f "$volume_key"
                ;;
              esac
            done
            return "$opened"
          }
          hand_sealing_key() {
            case "$1" in
            *:*)
              sealing_word=''${1#*:}
              mkdir -p "$2"
              (umask 0277; printf '%s' "''${sealing_word#*:}" > "$2/''${sealing_word%%:*}")
              ;;
            esac
          }
          open_locations() {
            attempt=0
            while [ "$attempt" -lt 3 ]; do
              attempt=$((attempt + 1))
              stty -echo
              printf 'Passphrase: '
              IFS= read -r phrase
              stty echo
              printf '\n'
              for candidate in $(card_keys "$phrase"); do
                if open_devices "''${candidate%%:*}" "$1"; then
                  hand_sealing_key "$candidate" "$1${sealing_directory}"
                  return 0
                fi
              done
              printf 'No key opens the disk.\n'
            done
            return 1
          }
        '';
      programs = [ early_programs.cryptsetup ] ++ unique assertion_programs;
      kernel.options = unique (early_options ++ factor_options);
    };
  lock_invocation = process.invocation "${coreutils}/bin/mkdir" [
    "--parents"
    "/run/cryptsetup"
  ];
  unlocking_devices = unlocking: {
    inherit (unlocking) name;
    value = unlocking.devices;
  };
  key_protection_modules = [ "cbc" ];
  sealing_key_removal = writeShellApplication {
    name = "sealing-key-removal";
    runtimeInputs = [ keyutils ];
    text = ''
      for key_identifier in $(keyctl rlist @u); do
        if ! description=$(keyctl rdescribe "$key_identifier"); then
          continue
        fi
        case "''${description##*;}" in
        ${keyring_prefix}*)
          keyctl unlink "$key_identifier" @u > /dev/null
          ;;
        esac
      done
    '';
  };
  format_probe = writeShellApplication {
    name = "cryptsetup-probe";
    runtimeInputs = [
      cryptsetup
      gnugrep
    ];
    text = ''
      for opened_device in "$@"; do
        if ! volume_status=$(cryptsetup status "$opened_device" 2>&1); then
          echo "probe: $opened_device not opened: $volume_status"
          exit 1
        fi
        if ! grep --quiet --extended-regexp '^ +type: +LUKS2$' <<< "$volume_status"; then
          echo "probe: $opened_device not opened as LUKS2"
          exit 1
        fi
      done
    '';
  };
  unlocking_paths = unlocking: map (device: device.path) unlocking.devices;
  overhead_mebibytes = 32;
  minimal_derivation = [
    "--pbkdf-memory"
    "32"
    "--pbkdf-parallel"
    "1"
    "--pbkdf-force-iterations"
    "4"
  ];
  derivation_arguments = {
    argon2id = minimal_derivation;
    argon2i = minimal_derivation;
    pbkdf2 = [
      "--pbkdf-force-iterations"
      "1000"
    ];
  };
  identifier_arguments =
    identifier:
    if identifier == null then
      [ ]
    else
      [
        "--uuid"
        identifier
      ];
  format_arguments =
    key_arguments: stated_format:
    [
      "--type"
      stated_format.version
      "--cipher"
      stated_format.cipher
      "--hash"
      stated_format.hash
      "--key-size"
      (toString stated_format.key.size)
      "--pbkdf"
      stated_format.key.derivation
    ]
    ++ key_arguments
    ++ identifier_arguments stated_format.identifier;
  random_key_arguments =
    stated_format: derivation_arguments.${stated_format.key.derivation};
  measurement_file =
    firmware: writeText "firmware-measurement" firmware.key.measurement;
  derivation_slot_arguments = stated_format: [
    "--pbkdf"
    stated_format.key.derivation
  ];
  minimal_slot_arguments =
    stated_format:
    derivation_slot_arguments stated_format
    ++ derivation_arguments.${stated_format.key.derivation};
  status = cymenixos.storage.installation_status;
  signature_probe = cymenixos.linux.signature_probe { inherit cymenixos; };
  creation_guard = cymenixos.linux.creation_guard { inherit cymenixos; };
  passphrase_slots = slot_arguments: ''
    while IFS= read -r passphrase || [ -n "$passphrase" ]; do
      cryptsetup luksAddKey ${slot_arguments} --key-file "$key_file" \
        "$device" <(printf '%s' "$passphrase")
    done < "$passphrase_file"'';
  creation_text =
    {
      program_name,
      command,
      stated_format,
    }:
    let
      slot_text = concatStringsSep " " (
        [ "--batch-mode" ] ++ derivation_slot_arguments stated_format
      );
      command_text =
        key_arguments:
        concatStringsSep " " (command ++ format_arguments key_arguments stated_format);
    in
    ''
      if [ -n "$key_file" ]; then
        ${command_text (random_key_arguments stated_format)} --key-file "$key_file" "$device"
        if [ -n "$passphrase_file" ]; then
          ${passphrase_slots slot_text}
        fi
        exit 0
      fi
      first_passphrase=""
      while IFS= read -r passphrase || [ -n "$passphrase" ]; do
        if [ -z "$passphrase" ]; then
          continue
        fi
        if [ -z "$first_passphrase" ]; then
          first_passphrase="$passphrase"
          ${command_text [ ]} --key-file <(printf '%s' "$passphrase") "$device"
          continue
        fi
        cryptsetup luksAddKey ${slot_text} --key-file <(printf '%s' "$first_passphrase") \
          "$device" <(printf '%s' "$passphrase")
      done < "$passphrase_file"
      if [ -z "$first_passphrase" ]; then
        echo "error: ${program_name}: no key for $device" >&2
        exit 1
      fi
    '';
  device_text = ''
    opening_key_presence() {
      cryptsetup open --test-passphrase --key-file <(printf '%s' "$1") "$2" 2> /dev/null
    }
    devices=("$@")
    if [ "''${#devices[@]}" -eq 0 ]; then
      for mapping in /sys/block/dm-*; do
        if [ ! -e "$mapping/dm/uuid" ]; then
          continue
        fi
        case "$(cat "$mapping/dm/uuid")" in
        CRYPT-LUKS*) ;;
        *) continue ;;
        esac
        for slave in "$mapping"/slaves/*; do
          devices+=("/dev/$(basename "$slave")")
        done
      done
    fi
  '';
  removal_program =
    let
      removal = writeShellApplication {
        name = "luks-removal";
        runtimeInputs = [
          coreutils
          cryptsetup
        ];
        text = device_text + ''
          valid_keys=()
          former_keys=()
          key_kind=valid
          while IFS= read -r key || [ -n "$key" ]; do
            if [ -z "$key" ]; then
              key_kind=former
            elif [ "$key_kind" = valid ]; then
              valid_keys+=("$key")
            else
              former_keys+=("$key")
            fi
          done
          if [ "''${#valid_keys[@]}" -eq 0 ] || [ "''${#former_keys[@]}" -eq 0 ]; then
            echo "error: luks-removal: a valid key and a former key are necessary" >&2
            exit 1
          fi
          if [ "''${#devices[@]}" -eq 0 ]; then
            echo "error: luks-removal: no volume of LUKS is open" >&2
            exit 1
          fi
          for former_key in "''${former_keys[@]}"; do
            for valid_key in "''${valid_keys[@]}"; do
              if [ "$former_key" = "$valid_key" ]; then
                echo "error: luks-removal: a former key is valid" >&2
                exit 1
              fi
            done
          done
          for device in "''${devices[@]}"; do
            for valid_key in "''${valid_keys[@]}"; do
              if ! opening_key_presence "$valid_key" "$device"; then
                echo "error: luks-removal: a valid key does not open $device" >&2
                exit 1
              fi
            done
          done
          for device in "''${devices[@]}"; do
            for former_key in "''${former_keys[@]}"; do
              while opening_key_presence "$former_key" "$device"; do
                cryptsetup luksRemoveKey --batch-mode "$device" <(printf '%s' "$former_key")
                echo "luks-removal: $device loses a slot of a former key"
              done
            done
          done
        '';
      };
    in
    "${removal}/bin/luks-removal";
  addition_program =
    stated_format:
    let
      slot_text = concatStringsSep " " (
        [ "--batch-mode" ] ++ derivation_slot_arguments stated_format
      );
      addition = writeShellApplication {
        name = "luks-addition";
        runtimeInputs = [
          coreutils
          cryptsetup
        ];
        text = device_text + ''
          keys=()
          while IFS= read -r key || [ -n "$key" ]; do
            if [ -n "$key" ]; then
              keys+=("$key")
            fi
          done
          if [ "''${#keys[@]}" -eq 0 ]; then
            echo "luks-addition: no key arrived"
            exit 1
          fi
          if [ "''${#devices[@]}" -eq 0 ]; then
            echo "luks-addition: no volume of LUKS is open"
            exit 1
          fi
          for device in "''${devices[@]}"; do
            opening_key=""
            for key in "''${keys[@]}"; do
              if opening_key_presence "$key" "$device"; then
                opening_key="$key"
                break
              fi
            done
            if [ -z "$opening_key" ]; then
              echo "luks-addition: no key that arrived opens $device"
              exit 1
            fi
            for key in "''${keys[@]}"; do
              if opening_key_presence "$key" "$device"; then
                continue
              fi
              cryptsetup luksAddKey ${slot_text} \
                --key-file <(printf '%s' "$opening_key") "$device" <(printf '%s' "$key")
              if ! opening_key_presence "$key" "$device"; then
                echo "error: luks-addition: the new key does not open $device" >&2
                exit 1
              fi
              echo "luks-addition: $device admits one more key"
            done
          done
        '';
      };
    in
    "${addition}/bin/luks-addition";
  installation_programs =
    {
      stated_format,
      opening_arguments,
      key_source,
    }:
    let
      identifier_check = optionalString (stated_format.identifier != null) ''
        identifier=$(cryptsetup luksUUID "$device")
        if [ "$identifier" != "${stated_format.identifier}" ]; then
          echo "luks-probe: $device contains header $identifier"
          exit ${toString status.contradiction}
        fi
      '';
      probe = writeShellApplication {
        name = "luks-probe";
        runtimeInputs = [
          cryptsetup
          signature_probe
          util-linux
        ];
        text = ''
          device="$1"
          if signature-probe "$device" crypto_LUKS; then
            probe_status=0
          else
            probe_status=$?
          fi
          if [ "$probe_status" -eq ${toString status.contradiction} ] &&
            probed_format=$(blkid --probe --usages filesystem --match-tag TYPE \
              --output value "$device") &&
            [ -n "$probed_format" ]; then
            echo "luks-probe: $device contains the plaintext file system $probed_format"
            exit ${toString status.migration}
          fi
          if [ "$probe_status" -ne ${toString status.conformity} ]; then
            exit "$probe_status"
          fi
          ${identifier_check}key_file="''${2-}"
          if [ -z "$key_file" ]; then
            exit 0
          fi
          if cryptsetup open --test-passphrase --key-file "$key_file" "$device" 2> /dev/null; then
            exit 0
          fi
          while IFS= read -r key || [ -n "$key" ]; do
            if [ -z "$key" ]; then
              continue
            fi
            if cryptsetup open --test-passphrase --key-file <(printf '%s' "$key") "$device" \
              2> /dev/null; then
              exit 0
            fi
          done < "$key_file"
          echo "luks-probe: no key of the installation opens $device"
          exit ${toString status.contradiction}
        '';
      };
      creation = writeShellApplication {
        name = "luks-creation";
        runtimeInputs = [
          cryptsetup
          signature_probe
        ];
        text = ''
          device="$1"
          key_file="$2"
          passphrase_file="''${3-}"
          ${
            creation_guard {
              program_name = "luks-creation";
              format = "crypto_LUKS";
            }
          }${
            creation_text {
              program_name = "luks-creation";
              command = [ "cryptsetup luksFormat --batch-mode" ];
              inherit stated_format;
            }
          }
        '';
      };
      opening = writeShellApplication {
        name = "luks-opening";
        runtimeInputs = [ cryptsetup ];
        text = ''
          device="$1"
          name="$2"
          key_file="''${3-}"
          if [ -e "/dev/mapper/$name" ]; then
            exit 0
          fi
          opening_arguments=(${concatStringsSep " " opening_arguments})
          if [ -z "$key_file" ]; then
            DM_DISABLE_UDEV=1 cryptsetup open --type luks "''${opening_arguments[@]}" \
              "$device" "$name"
            exit 0
          fi
          if DM_DISABLE_UDEV=1 cryptsetup open --type luks "''${opening_arguments[@]}" \
            --key-file "$key_file" "$device" "$name" 2> /dev/null; then
            exit 0
          fi
          while IFS= read -r key || [ -n "$key" ]; do
            if [ -z "$key" ]; then
              continue
            fi
            if DM_DISABLE_UDEV=1 cryptsetup open --type luks "''${opening_arguments[@]}" \
              --key-file <(printf '%s' "$key") "$device" "$name" 2> /dev/null; then
              exit 0
            fi
          done < "$key_file"
          echo "error: luks-opening: no key of $key_file opens $device" >&2
          exit 2
        '';
      };
      closing = writeShellApplication {
        name = "luks-closing";
        runtimeInputs = [ cryptsetup ];
        text = ''
          name="$1"
          if [ -e "/dev/mapper/$name" ]; then
            DM_DISABLE_UDEV=1 cryptsetup close "$name"
            echo "luks-closing: $name closed"
          fi
        '';
      };
      growth = writeShellApplication {
        name = "luks-growth";
        runtimeInputs = [ cryptsetup ];
        text = ''
          name="$1"
          key_file="''${2-}"
          key_arguments=()
          if [ -n "$key_file" ]; then
            key_arguments=(--key-file "$key_file")
          fi
          DM_DISABLE_UDEV=1 cryptsetup resize "''${key_arguments[@]}" "$name"
        '';
      };
      encryption = writeShellApplication {
        name = "luks-encryption";
        runtimeInputs = [
          coreutils
          cryptsetup
        ];
        text = ''
          device="$1"
          key_file="$2"
          passphrase_file="''${3-}"
          work_directory=$(mktemp --directory)
          trap 'rm --recursive --force "$work_directory"' EXIT
          cd "$work_directory"
          export DM_DISABLE_UDEV=1
          ${creation_text {
            program_name = "luks-encryption";
            command = [
              "cryptsetup reencrypt --encrypt --batch-mode"
              "--reduce-device-size ${toString overhead_mebibytes}M"
            ];
            inherit stated_format;
          }}
        '';
      };
    in
    {
      probe = "${probe}/bin/luks-probe";
      creation = "${creation}/bin/luks-creation";
      opening = "${opening}/bin/luks-opening";
      closing = "${closing}/bin/luks-closing";
      growth = "${growth}/bin/luks-growth";
      migration = "${encryption}/bin/luks-encryption";
      inherit key_source;
    };
  writer_program =
    stated_format:
    let
      slot_arguments = minimal_slot_arguments stated_format;
      random_format_arguments = format_arguments (random_key_arguments stated_format) stated_format;
      writer_slot_text = concatStringsSep " " (
        [
          "--batch-mode"
          "--disable-locks"
        ]
        ++ slot_arguments
      );
    in
    writeShellApplication {
      name = "luks-writer";
      runtimeInputs = [ cryptsetup ];
      text = ''
        partition_file="$1"
        key_file="$2"
        passphrase_file="''${3-}"
        cryptsetup reencrypt --encrypt --batch-mode --disable-locks --resilience none \
          --reduce-device-size ${toString overhead_mebibytes}M \
          ${concatStringsSep " " random_format_arguments} \
          --key-file "$key_file" "$partition_file"
        device="$partition_file"
        if [ -n "$passphrase_file" ]; then
          ${passphrase_slots writer_slot_text}
        fi
      '';
    };
in
adapter {
  port = ports.system.storage.unlocking;
  name = "cryptsetup";
  kernel_interfaces = [ "linux" ];
  dependencies.realizations.unlocking = type.realizations "unlocking" channels.unlocking;
  realizations = [
    "drivers"
    "root"
    "early"
    "devices"
    "sealed_keys"
    "probes"
    "emulation"
  ];
  required_realizations = [ "root" ];
  settings = structure "cryptsetup" {
    format = installation_field format format_default;
    cipher_modules = field (type.list type.text) {
      default = [ "xts" ];
      cost = cost.reboot;
    };
    discard_requests = field type.boolean {
      default = false;
      cost = cost.reboot;
    };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      receptions = cymenixos.linux.offer_values dependencies.realizations.unlocking;
      factor_names = attrNames dependencies.factors;
      factor_port_key = ports.system.storage.unlocking.factors.key;
      recovery_policies = optional (node.recovery != null) {
        path = [ "recovery" ];
        policy = node.recovery;
      };
      policies = [
        {
          path = [ "policy" ];
          inherit (node) policy;
        }
      ]
      ++ recovery_policies;
      name_errors =
        stated:
        authentication.factor_errors {
          inherit (stated) path policy;
          names = factor_names;
          key = factor_port_key;
        };
      realization_error =
        stated:
        error.mismatch.type {
          inherit (stated) path;
          expectation =
            "a factor, a disjunction of factors, or a passphrase together with cards and at most"
            + " one firmware";
          finding = "a ${stated.policy.variant}";
        };
      factor_interface =
        factor_name: dependencies.factors.${factor_name} or { key.origin = null; };
      stated_key = factor_name: (factor_interface factor_name).key;
      phrase_secret =
        key:
        if (key.source or null) == null || (key.decryption or null) == null then
          null
        else
          {
            inherit (key) source decryption;
            name = key.secret_name;
          };
      assertion_presence =
        factor_name: ((factor_interface factor_name).assertion or null) != null;
      origin_presence =
        origin: policy:
        policy.variant == "factor" && (stated_key policy.factor).origin == origin;
      card_names =
        policy:
        if policy.variant == "factor" then
          [ policy.factor ]
        else if
          policy.variant == "disjunction"
          && all (member: member.variant == "factor") policy.policies
        then
          map (member: member.factor) policy.policies
        else
          [ ];
      conjunction_record =
        policy:
        let
          members = policy.policies;
          phrase_members = filter (origin_presence "console") members;
          firmware_members = filter (origin_presence "firmware") members;
          card_members = filter (
            member:
            !(origin_presence "console" member) && !(origin_presence "firmware" member)
          ) members;
          firmware_names = map (member: member.factor) firmware_members;
          names =
            if length card_members == 1 then card_names (head card_members) else [ ];
          card_factor =
            name: (stated_key name).origin == "card" && assertion_presence name;
          card_presence = names != [ ] && all card_factor names;
        in
        if
          policy.variant == "conjunction"
          && length firmware_members <= 1
          && length members == 2 + length firmware_members
          && length phrase_members == 1
          && card_presence
        then
          {
            name = concatStringsSep "+" (
              [ (head phrase_members).factor ] ++ names ++ firmware_names
            );
            key = {
              origin = "card_phrase";
              path = null;
              cards = map factor_interface names;
              passphrase = phrase_secret (stated_key (head phrase_members).factor);
              firmware =
                if firmware_members == [ ] then
                  null
                else
                  factor_interface (head firmware_names);
            };
          }
        else
          null;
      policy_alternatives =
        stated:
        let
          base_alternatives = authentication.alternatives stated.policy;
          conjunction = conjunction_record stated.policy;
        in
        if base_alternatives != null then
          base_alternatives
        else if conjunction != null then
          [ conjunction.name ]
        else
          null;
      conjunction_records = filter (record: record != null) (
        map (stated: conjunction_record stated.policy) policies
      );
      conjunction_keys = listToAttrs (
        map (record: {
          inherit (record) name;
          value = record.key;
        }) conjunction_records
      );
      factor_key =
        factor_name:
        if hasAttr factor_name conjunction_keys then
          conjunction_keys.${factor_name}
        else
          dependencies.factors.${factor_name}.key;
      conjunction_modules = concatMap (
        record:
        concatMap (factor: factor.key.modules or [ ]) (conjunction_factors record.key)
      ) conjunction_records;
      conjunction_contents = concatMap (
        record: concatMap (assertion: assertion.contents) (card_assertions record.key)
      ) conjunction_records;
      realization_absence = stated: policy_alternatives stated == null;
      unrealized_policies = filter realization_absence policies;
      factor_errors = concatMap name_errors policies;
      realization_errors = map realization_error unrealized_policies;
      card_alternative = factor_name: (stated_key factor_name).origin == "card";
      card_errors =
        stated:
        let
          stated_alternatives = policy_alternatives stated;
          card_alternatives =
            if stated_alternatives == null then
              [ ]
            else
              filter card_alternative stated_alternatives;
          card_error =
            factor_name:
            error.mismatch.type {
              inherit (stated) path;
              expectation = "a card together with a passphrase, since a card alone opens no volume";
              finding = "the card ${factor_name} alone";
            };
        in
        map card_error card_alternatives;
      identifier_errors =
        optional (settings.format.identifier != null && length locations > 1)
          (
            error.mismatch.type {
              path = [
                "format"
                "identifier"
              ];
              expectation = "one encrypted location, since the identifier names one header";
              finding = "${toString (length locations)} encrypted locations";
            }
          );
      errors =
        factor_errors
        ++ realization_errors
        ++ concatMap card_errors policies
        ++ identifier_errors;
      card_sealing = card: card.key.sealing or null;
      enrollment_sealing =
        card:
        if card_sealing card == null then
          null
        else
          { inherit (card_sealing card) salt; };
      enrollment_card = card: {
        inherit (card.key) relying_party salt;
        card_fingerprints = card.key.card_fingerprints or { };
        sealing = enrollment_sealing card;
      };
      sealed_cards = filter (card: card_sealing card != null) (
        concatMap (record: record.key.cards) conjunction_records
      );
      sealing_recipients = unique (
        concatMap (card: attrValues (card_sealing card).recipients) sealed_cards
      );
      first_conjunction_key =
        if conjunction_records == [ ] then null else (head conjunction_records).key;
      enrollment =
        if first_conjunction_key == null then
          null
        else
          {
            cards = map enrollment_card first_conjunction_key.cards;
            inherit (first_conjunction_key) passphrase;
            firmware =
              if first_conjunction_key.firmware == null then
                null
              else
                {
                  inherit (first_conjunction_key.firmware.key) source;
                  measurement = "${measurement_file first_conjunction_key.firmware}";
                };
            addition = addition_program settings.format;
            removal = removal_program;
          };
      opening_alternative = factor_name: !(card_alternative factor_name);
      alternatives = filter opening_alternative (
        concatMap policy_alternatives policies
      );
      file_factor =
        factor_name:
        let
          factor = dependencies.factors.${factor_name} or null;
        in
        factor != null
        && factor.key.origin == "file"
        && (factor.key.source or null) != null;
      file_factor_names = filter file_factor alternatives;
      factor_source = factor_name: dependencies.factors.${factor_name}.key.source;
      key_sources = map factor_source file_factor_names;
      writer = {
        program = "${writer_program settings.format}/bin/luks-writer";
        overhead = overhead_mebibytes * 1048576;
        key_source = if key_sources == [ ] then null else head key_sources;
      };
      opening_arguments = [
        "--disable-keyring"
      ]
      ++ optional settings.discard_requests "--allow-discards";
      locations = field_values [ "locations" ] receptions;
      location_unlocking =
        encrypted_location:
        let
          inherit (encrypted_location) location;
          base_name = cymenixos.linux.location_devices.mapper_name location;
          stated_copies = encrypted_location.copies;
          copy_count = length stated_copies;
          copy_record =
            index: copy:
            let
              name =
                if index == 0 then
                  base_name
                else
                  cymenixos.linux.location_devices.copy_mapper_name location copy.role;
            in
            {
              inherit name;
              device = copy.device.path;
            };
          copies = genList (
            index: copy_record index (elemAt stated_copies index)
          ) copy_count;
          first_copy = head copies;
          copy_multiplicity = copy_count > 1;
          absence_test =
            copy:
            optionalString copy_multiplicity "[ ! -e ${escapeShellArg copy.device} ] || ";
          presence_condition =
            copy:
            optionalString copy_multiplicity "[ -e ${escapeShellArg copy.device} ] && ";
          copy_opening =
            key_arguments: copy: absence_test copy + open_text key_arguments copy;
          single_attempt =
            factor_name:
            let
              stated_factor_key = factor_key factor_name;
              arguments = [
                "open"
                "--type"
                "luks"
              ]
              ++ opening_arguments
              ++ factor_arguments.${stated_factor_key.origin} stated_factor_key
              ++ [
                first_copy.device
                first_copy.name
              ];
            in
            process.invocation cryptsetup_program arguments;
          open_text =
            key_arguments: copy:
            let
              words = map escapeShellArg (
                [
                  cryptsetup_program
                  "open"
                  "--type"
                  "luks"
                ]
                ++ opening_arguments
                ++ key_arguments
                ++ [
                  copy.device
                  copy.name
                ]
              );
            in
            "${concatStringsSep " " words} || exit 1\n";
          copy_texts = {
            file =
              factor_key:
              "export PATH=${busybox}/bin\n"
              + concatMapStrings (copy_opening (factor_arguments.file factor_key)) copies;
            console =
              _:
              piped_unlock_text ''
                mkdir -p "$(dirname ${unlocking_challenge})"
                : > ${unlocking_challenge}
              '' "";
            card_phrase =
              stated_key:
              let
                assertion_directories = map dirOf (
                  concatMap (assertion: assertion.contents) (card_assertions stated_key)
                );
                search_path = concatStringsSep ":" (
                  [ "${busybox}/bin" ] ++ unique assertion_directories
                );
                card_preparation = ''
                  export PATH=${search_path}
                  mkdir -p "$(dirname ${unlocking_challenge})"
                ''
                + derivation_text {
                  inherit stated_key;
                  challenge_file = unlocking_challenge;
                  subject = base_name;
                };
                card_choice = ''
                  case "$phrase" in
                  key:*)
                    candidates=''${phrase#key:}
                    ;;
                  *)
                    candidates=$(card_keys "$phrase")
                    ;;
                  esac
                  for candidate in $candidates; do
                    phrase=''${candidate%%:*}
                    if open_copies; then
                      case "$candidate" in
                      *:*) sealing_key_retention "''${candidate#*:}" ;;
                      esac
                      ${key_retention}
                      exec 3>&-
                      rm -f "$pipe" ${unlocking_challenge}
                      exit 0
                    fi
                  done
                  printf 'No key opens %s.\n' ${escapeShellArg base_name} > /dev/console
                  continue
                '';
              in
              piped_unlock_text card_preparation card_choice;
          };
          piped_unlock_text =
            preparation: key_choice:
            let
              piped_text =
                copy:
                let
                  opening = open_text [ "--key-file=-" ] copy;
                  returning_opening = replaceStrings [ "|| exit 1" ] [ "|| return 1" ] opening;
                  presence_test = "[ -e /dev/mapper/${copy.name} ]";
                in
                "  ${absence_test copy}${presence_test} || "
                + "printf '%s' \"$phrase\" | ${returning_opening}";
              volume_text =
                copy:
                let
                  opening = open_text [ "--volume-key-file=${volume_key}" ] copy;
                  returning_opening = replaceStrings [ "|| exit 1" ] [ "|| return 1" ] opening;
                in
                ''
                  if ${presence_condition copy}[ ! -e /dev/mapper/${copy.name} ]; then
                    identifier=$(${cryptsetup_program} luksUUID ${escapeShellArg copy.device}) ||
                      return 1
                    [ -r "${volume_directory}/$identifier.key" ] || return 1
                    cp "${volume_directory}/$identifier.key" ${volume_key}
                    ${returning_opening}
                    rm -f ${volume_key} "${volume_directory}/$identifier.key"
                  fi
                '';
            in
            ''
              export PATH=${busybox}/bin
              sealing_key_retention() {
                key_identifier=$(printf '%s' "''${1#*:}" |
                  ${keyctl} padd user "${keyring_prefix}''${1%%:*}" @u)
                ${keyctl} setperm "$key_identifier" 0x3f3f0000
                ${keyctl} timeout "$key_identifier" 3600
              }
            ''
            + preparation
            + ''
              pipe=${unlocking_pipe}
              mkdir -p "$(dirname "$pipe")"
              if [ ! -p "$pipe" ]; then
                mkfifo "$pipe"
              fi
              volume_copies() {
            ''
            + concatMapStrings volume_text copies
            + ''
              }
              open_copies() {
            ''
            + concatMapStrings piped_text copies
            + ''
              }
              if volume_copies; then
                for sealing_file in ${sealing_directory}/*; do
                  if [ -f "$sealing_file" ]; then
                    sealing_key_retention "''${sealing_file##*/}:$(cat "$sealing_file")"
                  fi
                done
                rm -rf ${sealing_directory}
                exit 0
              fi
              if [ -r ${unlocking_key} ]; then
                phrase=$(cat ${unlocking_key})
                if open_copies; then
                  exit 0
                fi
              fi
              exec 3<> "$pipe"
              (
                while [ ! -r ${unlocking_key} ]; do
                  sleep 0.2
                done
                printf 'opened\n' >&3
              ) &
              key_watcher=$!
              stop_key_watcher() {
                if [ -d "/proc/$key_watcher" ] && ! kill "$key_watcher" &&
                  [ -d "/proc/$key_watcher" ]; then
                  printf 'error: unlocker: watcher %s of the key not stopped\n' "$key_watcher" >&2
                fi
              }
              trap stop_key_watcher EXIT
              attempt=0
              while [ "$attempt" -lt 3 ]; do
                (
                  stty -echo < /dev/console
                  printf 'Enter passphrase for %s: ' ${escapeShellArg base_name} > /dev/console
                  IFS= read -r console_phrase < /dev/console
                  stty echo < /dev/console
                  printf '\n' > /dev/console
                  printf '%s\n' "$console_phrase" >&3
                ) &
                reader=$!
                IFS= read -r phrase <&3
                if [ -d "/proc/$reader" ] && ! kill "$reader" && [ -d "/proc/$reader" ]; then
                  printf 'error: unlocker: reader %s of the console not stopped\n' "$reader" >&2
                fi
                if ! stty echo < /dev/console; then
                  printf 'error: unlocker: echo of the console not restored\n' >&2
                fi
                if [ -z "$phrase" ]; then
                  continue
                fi
                if [ "$phrase" = opened ]; then
                  phrase=$(cat ${unlocking_key})
                  if open_copies; then
                    exec 3>&-
                    rm -f "$pipe" ${unlocking_challenge}
                    exit 0
                  fi
                  continue
                fi
                case "$phrase" in
                sealed:*)
                  for word in ''${phrase#sealed:}; do
                    sealing_key_retention "$word"
                  done
                  continue
                  ;;
                esac
                attempt=$((attempt + 1))
            ''
            + key_choice
            + ''
                if open_copies; then
                  ${key_retention}
                  exec 3>&-
                  rm -f "$pipe" ${unlocking_challenge}
                  exit 0
                fi
                printf 'No key opens %s.\n' ${escapeShellArg base_name} > /dev/console
              done
              exec 3>&-
              rm -f "$pipe" ${unlocking_challenge}
              exit 1
            '';
          copy_attempt =
            factor_name:
            let
              stated_factor_key = factor_key factor_name;
            in
            process.invocation "${busybox}/bin/busybox" [
              "sh"
              "-c"
              (copy_texts.${stated_factor_key.origin} stated_factor_key)
            ];
          attempt =
            factor_name:
            (
              if copy_multiplicity || (factor_key factor_name).origin != "file" then
                copy_attempt
              else
                single_attempt
            )
              factor_name
            // {
              environment = device_mapper_environment;
            };
          attempts = map attempt alternatives;
          attempt_count = length attempts;
          reversed_attempt = index: elemAt attempts (attempt_count - 1 - index);
          reversed_attempts = genList reversed_attempt attempt_count;
          fallback_invocation =
            fallback: attempt_invocation:
            let
              program = invocation_program.executable {
                name = "unlock-${base_name}";
                invocations = [ attempt_invocation ];
                rescue = fallback;
              };
            in
            process.invocation program [ ];
          last_invocation = head reversed_attempts;
          unlock_invocation = foldl' fallback_invocation last_invocation (
            tail reversed_attempts
          );
          device_invocation =
            copy:
            process.invocation "${coreutils}/bin/test" [
              "-e"
              copy.device
            ]
            // {
              inherit retry;
            };
          device_invocations =
            if copy_multiplicity then
              [
                (process.invocation copy_presence (
                  [ (cymenixos.storage.location_key location) ] ++ map (copy: copy.device) copies
                ))
              ]
            else
              map device_invocation copies;
          copy_device = copy: {
            path = "/dev/mapper/${copy.name}";
            firmware_drivers = null;
          };
        in
        {
          name = cymenixos.storage.location_key location;
          work = {
            inherit location;
            stage = "opening";
            invocations = device_invocations ++ [ unlock_invocation ];
          };
          devices = map copy_device copies;
        };
      unlockings = map location_unlocking locations;
      unlocking_work = unlocking: unlocking.work;
      key_removal_invocation = process.invocation "${busybox}/bin/busybox" [
        "rm"
        "-f"
        unlocking_key
      ];
      firewire_modules = [
        "firewire_core"
        "firewire_ohci"
        "firewire_sbp2"
      ];
      outcome = {
        interface = {
          devices = listToAttrs (map unlocking_devices unlockings);
          pipe = unlocking_pipe;
          inherit writer;
          installation =
            installation_programs {
              stated_format = settings.format;
              inherit opening_arguments;
              inherit (writer) key_source;
            }
            // {
              inherit enrollment;
            };
          early_opening =
            if first_conjunction_key == null then
              null
            else
              early_opening first_conjunction_key;
          realization = {
            emulation = optional (unlockings != [ ]) {
              passphrase_prompts = [
                "Passphrase: "
                "Enter passphrase for"
              ];
              refusal_reports = [ "No key opens" ];
            };
            probes = optional (unlockings != [ ]) {
              probes = [
                {
                  name = "unlocking";
                  invocation = process.invocation "${format_probe}/bin/cryptsetup-probe" (
                    concatMap unlocking_paths unlockings
                  );
                  expectation = "every encrypted location opened as LUKS2";
                }
              ];
            };
            sealed_keys = [
              {
                inherit keyring_prefix;
                recipients = sealing_recipients;
              }
            ];
            drivers = [ { modules.refusals = firewire_modules; } ];
            root = [
              {
                programs = [ cryptsetup ];
                phases.completion = optional (sealed_cards != [ ]) (
                  process.invocation "${sealing_key_removal}/bin/sealing-key-removal" [ ]
                );
              }
            ];
            early = [
              {
                modules.demand = key_protection_modules;
                modules.start = [
                  "dm_mod"
                  "dm_crypt"
                ]
                ++ settings.cipher_modules
                ++ unique conjunction_modules;
                phases = {
                  devices = [ lock_invocation ];
                  block_device = map unlocking_work unlockings;
                  completion = optional (unlockings != [ ]) key_removal_invocation;
                };
                contents = [
                  cryptsetup_program
                  keyctl
                ]
                ++ unique conjunction_contents;
              }
            ];
            devices = [ { rules.derivations = [ device_mapper_rules ]; } ];
          };
        };
      };
    in
    if errors == [ ] then outcome else error_outcome outcome errors;
}

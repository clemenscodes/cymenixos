{ cymenixos, ... }:
let
  inherit (builtins)
    all
    attrNames
    concatLists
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
    contribution
    cost
    error
    packages
    plan_file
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
    lib
    libfido2
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    optional
    optionals
    optionalString
    ;
  inherit (cymenixos.storage) error_outcome;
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
  unlocking_pipe = "/run/cymenixos/unlocking";
  unlocking_key = "/run/cymenixos/unlocking.key";
  key_keeping = ''
    (umask 0277; printf '%s' "$phrase" > ${unlocking_key})
  '';
  unlocking_challenge = "/run/cymenixos/unlocking.challenge";
  client_data_hash = "AAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAAA=";
  card_modules = [
    "usbhid"
    "hid_generic"
    "xhci_pci"
    "ehci_pci"
  ];
  lock_step = process.step "unlocking locks" (process.invocation
    "${coreutils}/bin/mkdir"
    [
      "--parents"
      "/run/cryptsetup"
    ]
  ) { };
  unlocking_devices = unlocking: {
    inherit (unlocking) name;
    value = unlocking.devices;
  };
  key_protection_modules = [ "cbc" ];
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
    stated_format:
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
    ++ derivation_arguments.${stated_format.key.derivation}
    ++ identifier_arguments stated_format.identifier;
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
        text = ''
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
          volume_count=0
          for mapping in /sys/block/dm-*; do
            if [ ! -e "$mapping/dm/uuid" ]; then
              continue
            fi
            identifier=$(cat "$mapping/dm/uuid")
            case "$identifier" in
            CRYPT-LUKS*) ;;
            *) continue ;;
            esac
            for slave in "$mapping"/slaves/*; do
              device="/dev/$(basename "$slave")"
              volume_count=$((volume_count + 1))
              opening_key=""
              for key in "''${keys[@]}"; do
                if cryptsetup open --test-passphrase --key-file <(printf "%s" "$key") \
                  "$device"; then
                  opening_key="$key"
                  break
                fi
              done
              if [ -z "$opening_key" ]; then
                echo "luks-addition: no key that arrived opens $device"
                exit 1
              fi
              for key in "''${keys[@]}"; do
                if ! cryptsetup open --test-passphrase --key-file <(printf "%s" "$key") \
                  "$device"; then
                  cryptsetup luksAddKey ${slot_text} \
                    --key-file <(printf "%s" "$opening_key") \
                    "$device" <(printf "%s" "$key")
                  echo "luks-addition: $device admits one more card"
                fi
              done
            done
          done
          if [ "$volume_count" -eq 0 ]; then
            echo "luks-addition: no volume of LUKS is open"
            exit 1
          fi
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
      derivation_slot_text = concatStringsSep " " (
        [ "--batch-mode" ] ++ derivation_slot_arguments stated_format
      );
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
          if [ "$probe_status" -eq ${toString status.contradiction} ]; then
            found_format=$(blkid --probe --match-tag TYPE --output value "$device")
            case "$found_format" in
            ext4 | btrfs)
              echo "luks-probe: $device contains plaintext $found_format, which reencrypt encrypts"
              exit ${toString status.migration}
              ;;
            esac
          fi
          if [ "$probe_status" -ne ${toString status.presence} ]; then
            exit "$probe_status"
          fi
          ${identifier_check}key_file="''${2-}"
          if [ -n "$key_file" ] &&
            ! cryptsetup open --test-passphrase --key-file "$key_file" "$device"; then
            echo "luks-probe: no key of the installation opens $device"
            exit ${toString status.contradiction}
          fi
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
          }cryptsetup luksFormat --batch-mode \
            ${concatStringsSep " " (format_arguments stated_format)} \
            --key-file "$key_file" "$device"
          if [ -n "$passphrase_file" ]; then
            ${passphrase_slots derivation_slot_text}
          fi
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
          key_arguments=()
          if [ -n "$key_file" ]; then
            key_arguments=(--key-file "$key_file")
          fi
          DM_DISABLE_UDEV=1 cryptsetup open --type luks \
            ${concatStringsSep " " opening_arguments} "''${key_arguments[@]}" \
            "$device" "$name"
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
          DM_DISABLE_UDEV=1 cryptsetup reencrypt --encrypt --batch-mode \
            ${concatStringsSep " " (format_arguments stated_format)} \
            --reduce-device-size ${toString overhead_mebibytes}M \
            --key-file "$key_file" "$device"
          if [ -n "$passphrase_file" ]; then
            ${passphrase_slots derivation_slot_text}
          fi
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
          ${concatStringsSep " " (format_arguments stated_format)} \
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
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.startup.kernel
    ports.flavors.base.hierarchy
    ports.flavors.hardware.devices
  ];
  settings = structure "cryptsetup" {
    format = installation_field format format_default;
    cipher_modules = field (type.list type.text) {
      default = [ "xts" ];
      cost = cost.reboot;
    };
    discard_requests =
      field
        (type.enumeration [
          "forwarding"
          "refusal"
        ])
        {
          default = "refusal";
          cost = cost.reboot;
        };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      contributions,
      ...
    }:
    let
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
      stated_key =
        factor_name:
        (dependencies.factors.${factor_name} or { key.origin = null; }).key;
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
          card_presence =
            names != [ ] && all (name: (stated_key name).origin == "card") names;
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
              cards = map stated_key names;
              passphrase_source = (stated_key (head phrase_members).factor).source or null;
              firmware =
                if firmware_members == [ ] then null else stated_key (head firmware_names);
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
      card_presence_of_machine = conjunction_records != [ ];
      firmware_modules = concatMap (
        record: if record.key.firmware == null then [ ] else record.key.firmware.modules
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
        optional (settings.format.identifier != null && length places > 1)
          (
            error.mismatch.type {
              path = [
                "format"
                "identifier"
              ];
              expectation = "one encrypted place, since the identifier names one header";
              finding = "${toString (length places)} encrypted places";
            }
          );
      errors =
        factor_errors
        ++ realization_errors
        ++ concatMap card_errors policies
        ++ identifier_errors;
      enrollment_card = card: {
        inherit (card) relying_party salt;
        card_fingerprints = card.card_fingerprints or { };
      };
      enrollment =
        if conjunction_records == [ ] then
          null
        else
          let
            conjunction_key = (head conjunction_records).key;
          in
          {
            cards = map enrollment_card conjunction_key.cards;
            inherit (conjunction_key) passphrase_source;
            firmware_source =
              if conjunction_key.firmware == null then
                null
              else
                conjunction_key.firmware.source;
            addition = addition_program settings.format;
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
      ++ optional (settings.discard_requests == "forwarding") "--allow-discards";
      places = contribution.values [ "places" ] contributions;
      place_unlocking =
        encrypted_place:
        let
          inherit (encrypted_place) place;
          base_name = cymenixos.storage.mapper_name place;
          step_name = (cymenixos.storage.opened_device place).step;
          stated_copies = encrypted_place.copies;
          copy_count = length stated_copies;
          copy_record =
            index: copy:
            let
              name =
                if index == 0 then
                  base_name
                else
                  cymenixos.storage.copy_mapper_name place copy.role;
            in
            {
              inherit name;
              device = copy.device.path;
              device_predecessors = optional (copy.device.step != null) copy.device.step;
            };
          copies = genList (
            index: copy_record index (elemAt stated_copies index)
          ) copy_count;
          first_copy = head copies;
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
              + concatMapStrings (open_text (factor_arguments.file factor_key)) copies;
            console = _: piped_unlock_text "" "";
            card_phrase =
              stated_key:
              let
                card_line = card: "${card.relying_party} ${card.salt}\n";
                challenge_text = concatMapStrings card_line stated_key.cards;
                firmware = stated_key.firmware or null;
                firmware_text = optionalString (firmware != null) ''
                  firmware_digest=""
                  if firmware_image=$(sha256sum < ${escapeShellArg firmware.source}); then
                    firmware_digest=''${firmware_image%% *}
                  else
                    printf 'The firmware %s is unreadable.\n' ${escapeShellArg firmware.source} \
                      > /dev/console
                  fi
                '';
                key_text =
                  if firmware == null then
                    ''printf '%s\n%s' "$1" "$secret"''
                  else
                    ''printf '%s\n%s\n%s' "$1" "$secret" "$firmware_digest"'';
                card_preparation = ''
                  export PATH=${busybox}/bin:${lib.getBin libfido2}/bin
                  mkdir -p "$(dirname ${unlocking_challenge})"
                  printf '%s' ${escapeShellArg challenge_text} > ${unlocking_challenge}
                ''
                + firmware_text
                + ''
                  fido_devices() {
                    for card_path in /sys/class/hidraw/*; do
                      descriptor="$card_path/device/report_descriptor"
                      if [ -r "$descriptor" ] &&
                        [ "$(od -An -tx1 -N3 "$descriptor" | tr -d ' ')" = 06d0f1 ]; then
                        echo "/dev/$(basename "$card_path")"
                      fi
                    done
                  }
                  card_devices() {
                    card_wait=0
                    while [ "$card_wait" -lt 120 ]; do
                      card_list=$(fido_devices)
                      if [ -n "$card_list" ]; then
                        printf '%s\n' "$card_list"
                        return 0
                      fi
                      if [ "$card_wait" -eq 0 ]; then
                        printf 'Plug a card into the machine.\n' > /dev/console
                      fi
                      card_wait=$((card_wait + 1))
                      sleep 0.5
                    done
                    printf 'No card is plugged into the machine.\n' > /dev/console
                    return 1
                  }
                  card_keys() {
                    card_devices | while read -r card_device; do
                      while read -r relying_party salt; do
                        printf 'Touch the card for %s.\n' ${escapeShellArg base_name} > /dev/console
                        answer=$(printf '%s\n' ${client_data_hash} "$relying_party" "$salt" \
                          | fido2-assert -G -r -h "$card_device") || continue
                        printf '%s\n' "$answer" | awk 'NR % 6 == 0' | while read -r secret; do
                          ${key_text} | sha256sum | cut -d " " -f 1
                        done
                      done < ${unlocking_challenge}
                    done
                  }
                '';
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
                    phrase=$candidate
                    if open_copies; then
                      ${key_keeping}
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
                "  ${presence_test} || printf '%s' \"$phrase\" | ${returning_opening}";
            in
            ''
              export PATH=${busybox}/bin
            ''
            + preparation
            + ''
              pipe=${unlocking_pipe}
              mkdir -p "$(dirname "$pipe")"
              if [ ! -p "$pipe" ]; then
                mkfifo "$pipe"
              fi
              open_copies() {
            ''
            + concatMapStrings piped_text copies
            + ''
              }
              if [ -r ${unlocking_key} ]; then
                phrase=$(cat ${unlocking_key})
                if open_copies; then
                  exit 0
                fi
              fi
              exec 3<> "$pipe"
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
                kill "$reader" || true
                stty echo < /dev/console || true
                if [ -z "$phrase" ]; then
                  continue
                fi
                attempt=$((attempt + 1))
            ''
            + key_choice
            + ''
                if open_copies; then
                  ${key_keeping}
                  exec 3>&-
                  rm -f "$pipe"
                  exit 0
                fi
                printf 'No key opens %s.\n' ${escapeShellArg base_name} > /dev/console
              done
              exec 3>&-
              rm -f "$pipe"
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
          attempt = factor_name: {
            name = factor_name;
            invocation =
              (
                if copy_count > 1 || (factor_key factor_name).origin != "file" then
                  copy_attempt
                else
                  single_attempt
              )
                factor_name
              // {
                environment = device_mapper_environment;
              };
          };
          attempts = map attempt alternatives;
          attempt_count = length attempts;
          reversed_attempt = index: elemAt attempts (attempt_count - 1 - index);
          reversed_attempts = genList reversed_attempt attempt_count;
          fallback_invocation =
            fallback: stated_attempt:
            let
              inherit (stated_attempt) invocation;
              attempt_step = process.step stated_attempt.name invocation { };
              plan = plan_file.executable "unlock-${base_name}" {
                steps = [ attempt_step ];
                rescue = fallback;
              };
            in
            process.invocation "${plan}" [ ];
          last_invocation = (head reversed_attempts).invocation;
          unlock_invocation = foldl' fallback_invocation last_invocation (
            tail reversed_attempts
          );
          device_step =
            copy:
            process.step
              "${step_name} device${optionalString (copy_count > 1) " ${copy.name}"}"
              (process.invocation "${coreutils}/bin/test" [
                "-e"
                copy.device
              ])
              {
                predecessors = [
                  "modules"
                  "device_preparation"
                  "console"
                ]
                ++ copy.device_predecessors;
                inherit retry;
              };
          device_steps = map device_step copies;
          unlock_step = process.step step_name unlock_invocation {
            predecessors = map (step: step.name) device_steps ++ [ lock_step.name ];
          };
          copy_device = copy: {
            path = "/dev/mapper/${copy.name}";
            step = step_name;
            firmware_drivers = null;
          };
        in
        {
          name = cymenixos.storage.place_key place;
          steps = device_steps ++ [ unlock_step ];
          devices = map copy_device copies;
        };
      unlockings = map place_unlocking places;
      unlock_step_of = unlocking: elemAt unlocking.steps (length unlocking.steps - 1);
      unlock_step_name = unlocking: (unlock_step_of unlocking).name;
      chained_steps =
        index: unlocking:
        let
          unlock = unlock_step_of unlocking;
          previous_names = optional (index > 0) (
            unlock_step_name (elemAt unlockings (index - 1))
          );
          chained_unlock = unlock // {
            predecessors = unlock.predecessors ++ previous_names;
          };
        in
        genList (elemAt unlocking.steps) (length unlocking.steps - 1)
        ++ [ chained_unlock ];
      key_removal_step =
        process.step "unlocking key removal"
          (process.invocation "${busybox}/bin/busybox" [
            "rm"
            "-f"
            unlocking_key
          ])
          {
            predecessors = map unlock_step_name unlockings;
          };
      partition_steps =
        concatLists (
          genList (index: chained_steps index (elemAt unlockings index)) (
            length unlockings
          )
        )
        ++ optional (unlockings != [ ]) key_removal_step;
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
        };
        contributions = [
          (contribution ports.flavors.startup.kernel {
            modules.refusals = firewire_modules;
          })
          (contribution ports.flavors.base.hierarchy {
            programs = [ cryptsetup ];
          })
          (contribution ports.flavors.startup.initramfs {
            modules.demand = key_protection_modules;
            modules.start = [
              "dm_mod"
              "dm_crypt"
            ]
            ++ settings.cipher_modules
            ++ optionals card_presence_of_machine card_modules
            ++ firmware_modules;
            steps.block_device = [ lock_step ] ++ partition_steps;
            contents = [
              cryptsetup_program
            ]
            ++ optional card_presence_of_machine "${lib.getBin libfido2}/bin/fido2-assert";
          })
          (contribution ports.flavors.hardware.devices {
            rules.derivations = [ device_mapper_rules ];
          })
        ];
      };
    in
    if errors == [ ] then outcome else error_outcome outcome errors;
}

{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    elemAt
    filter
    foldl'
    genList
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
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    concatMapStrings
    escapeShellArg
    optional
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
  lock_step = process.step "unlocking locks" (process.invocation
    "${coreutils}/bin/mkdir"
    [
      "--parents"
      "/run/cryptsetup"
    ]
  ) { };
  unlocking_steps = unlocking: unlocking.steps;
  unlocking_devices = unlocking: unlocking.devices;
  partition_devices = {
    identifier = partition: "/dev/disk/by-partuuid/${partition.identifier}";
    label = partition: "/dev/disk/by-partlabel/${partition.partition}";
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
  installation_programs =
    {
      stated_format,
      discard_arguments,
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
          ${identifier_check}'';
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
            cryptsetup luksAddKey --batch-mode \
              ${concatStringsSep " " (derivation_slot_arguments stated_format)} \
              --key-file "$key_file" "$device" "$passphrase_file"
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
            ${concatStringsSep " " discard_arguments} "''${key_arguments[@]}" \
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
            cryptsetup luksAddKey --batch-mode \
              ${concatStringsSep " " (derivation_slot_arguments stated_format)} \
              --key-file "$key_file" "$device" "$passphrase_file"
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
        if [ -n "$passphrase_file" ]; then
          cryptsetup luksAddKey --batch-mode --disable-locks \
            ${concatStringsSep " " slot_arguments} \
            --key-file "$key_file" "$partition_file" "$passphrase_file"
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
          expectation = "a factor or a disjunction of factors";
          finding = "a ${stated.policy.variant}";
        };
      policy_alternatives = stated: authentication.alternatives stated.policy;
      realization_absence = stated: policy_alternatives stated == null;
      unrealized_policies = filter realization_absence policies;
      factor_errors = concatMap name_errors policies;
      realization_errors = map realization_error unrealized_policies;
      identifier_errors =
        optional (settings.format.identifier != null && length partitions > 1)
          (
            error.mismatch.type {
              path = [
                "format"
                "identifier"
              ];
              expectation = "one encrypted partition, since the identifier names one header";
              finding = "${toString (length partitions)} encrypted partitions";
            }
          );
      errors = factor_errors ++ realization_errors ++ identifier_errors;
      alternatives = concatMap policy_alternatives policies;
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
      discard_arguments = optional (
        settings.discard_requests == "forwarding"
      ) "--allow-discards";
      partitions = contribution.values [ "partitions" ] contributions;
      partition_unlocking =
        partition:
        let
          base_name = "${partition.pool}-${partition.partition}";
          step_name = "unlocking ${base_name}";
          stated_copies =
            if (partition.copies or [ ]) == [ ] then
              [
                {
                  role = null;
                  inherit (partition) identifier;
                }
              ]
            else
              partition.copies;
          copy_count = length stated_copies;
          copy_record =
            index: copy:
            let
              name = if index == 0 then base_name else "${base_name}-${copy.role}";
              copy_partition = partition // {
                inherit (copy) identifier;
              };
            in
            {
              inherit name;
              inherit (copy) identifier;
              device = partition_devices.${partition.reference} copy_partition;
            };
          copies = genList (
            index: copy_record index (elemAt stated_copies index)
          ) copy_count;
          first_copy = head copies;
          single_attempt =
            factor_name:
            let
              factor_key = dependencies.factors.${factor_name}.key;
              arguments = [
                "open"
                "--type"
                "luks"
              ]
              ++ discard_arguments
              ++ factor_arguments.${factor_key.origin} factor_key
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
                ++ discard_arguments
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
            console =
              _:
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
                  if open_copies; then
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
          };
          copy_attempt =
            factor_name:
            let
              factor_key = dependencies.factors.${factor_name}.key;
            in
            process.invocation "${busybox}/bin/busybox" [
              "sh"
              "-c"
              (copy_texts.${factor_key.origin} factor_key)
            ];
          attempt = factor_name: {
            name = factor_name;
            invocation =
              (
                if
                  copy_count > 1 || dependencies.factors.${factor_name}.key.origin == "console"
                then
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
                ];
                inherit retry;
              };
          device_steps = map device_step copies;
          unlock_step = process.step step_name unlock_invocation {
            predecessors = map (step: step.name) device_steps ++ [ lock_step.name ];
          };
          copy_device = copy: {
            name = copy.identifier;
            value = {
              path = "/dev/mapper/${copy.name}";
              step = step_name;
            };
          };
        in
        {
          steps = device_steps ++ [ unlock_step ];
          devices = map copy_device copies;
        };
      unlockings = map partition_unlocking partitions;
      partition_steps = concatMap unlocking_steps unlockings;
      firewire_modules = [
        "firewire_core"
        "firewire_ohci"
        "firewire_sbp2"
      ];
      outcome = {
        interface = {
          devices = listToAttrs (concatMap unlocking_devices unlockings);
          pipe = unlocking_pipe;
          inherit writer;
          installation = installation_programs {
            stated_format = settings.format;
            inherit discard_arguments;
            inherit (writer) key_source;
          };
        };
        contributions = [
          (contribution ports.flavors.startup.kernel {
            blacklisted_modules = firewire_modules;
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
            ++ settings.cipher_modules;
            steps.block_device = [ lock_step ] ++ partition_steps;
            contents = [ cryptsetup_program ];
          })
          (contribution ports.flavors.hardware.devices {
            rules.derivations = [ device_mapper_rules ];
          })
        ];
      };
    in
    if errors == [ ] then outcome else error_outcome outcome errors;
}

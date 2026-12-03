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
    coreutils
    cryptsetup
    device_mapper_rules
    lib
    writeShellApplication
    ;
  inherit (lib) optional;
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
  lock_step = process.step "unlocking locks" (process.invocation
    "${coreutils}/bin/mkdir"
    [
      "--parents"
      "/run/cryptsetup"
    ]
  ) { };
  unlocking_steps = unlocking: unlocking.steps;
  unlocking_device = unlocking: {
    name = unlocking.identifier;
    value = unlocking.device;
  };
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
  writer_program =
    stated_format:
    let
      format_arguments = [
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
      slot_arguments = [
        "--pbkdf"
        stated_format.key.derivation
      ]
      ++ derivation_arguments.${stated_format.key.derivation};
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
          ${concatStringsSep " " format_arguments} \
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
          name = "${partition.pool}-${partition.partition}";
          step_name = "unlocking ${name}";
          device = partition_devices.${partition.reference} partition;
          attempt =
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
                device
                name
              ];
            in
            {
              name = factor_name;
              invocation = process.invocation cryptsetup_program arguments // {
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
              plan = plan_file.executable "unlock-${name}" {
                steps = [ attempt_step ];
                rescue = fallback;
              };
            in
            process.invocation "${plan}" [ ];
          last_invocation = (head reversed_attempts).invocation;
          unlock_invocation = foldl' fallback_invocation last_invocation (
            tail reversed_attempts
          );
          device_test = process.invocation "${coreutils}/bin/test" [
            "-e"
            device
          ];
          device_step = process.step "${step_name} device" device_test {
            predecessors = [
              "modules"
              "device_preparation"
              "console"
            ];
            inherit retry;
          };
          unlock_step = process.step step_name unlock_invocation {
            predecessors = [
              device_step.name
              lock_step.name
            ];
          };
        in
        {
          inherit (partition) identifier;
          steps = [
            device_step
            unlock_step
          ];
          device = {
            path = "/dev/mapper/${name}";
            step = step_name;
          };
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
          devices = listToAttrs (map unlocking_device unlockings);
          inherit writer;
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

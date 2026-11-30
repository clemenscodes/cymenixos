{
  core,
  ports,
  packages,
  plan_file,
  ...
}:
let
  inherit (builtins)
    attrNames
    concatMap
    elemAt
    filter
    foldl'
    genList
    head
    length
    listToAttrs
    tail
    ;
  inherit (packages) coreutils cryptsetup lib;
  inherit (lib) optional;
  inherit (core.module_system)
    adapter
    contribution
    cost
    error
    structure
    type
    ;
  inherit (core) authentication process;
  inherit (core.storage) error_outcome;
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
  };
  factor_arguments = {
    file = factor_key: [
      "--key-file"
      factor_key.path
    ];
    console = _: [ ];
  };
  retry = core.storage.device_retry;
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
in
adapter {
  port = ports.system.storage.unlocking;
  name = "cryptsetup";
  receivers = [
    ports.flavors.startup.initramfs
    ports.flavors.startup.kernel
    ports.flavors.base.hierarchy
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
      errors = factor_errors ++ realization_errors;
      alternatives = concatMap policy_alternatives policies;
      discard_arguments = optional (
        settings.discard_requests == "forwarding"
      ) "--allow-discards";
      partitions = contribution.values [ "partitions" ] contributions;
      partition_unlocking =
        partition:
        let
          name = "${partition.pool}-${partition.partition}";
          step_name = "unlocking ${name}";
          device = "/dev/disk/by-partuuid/${partition.identifier}";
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
        interface.devices = listToAttrs (map unlocking_device unlockings);
        contributions = [
          (contribution ports.flavors.startup.kernel {
            blacklisted_modules = firewire_modules;
          })
          (contribution ports.flavors.base.hierarchy {
            programs = [ cryptsetup ];
          })
          (contribution ports.flavors.startup.initramfs {
            modules.start = [
              "dm_mod"
              "dm_crypt"
            ]
            ++ settings.cipher_modules;
            steps.block_device = [ lock_step ] ++ partition_steps;
            contents = [ cryptsetup_program ];
          })
        ];
      };
    in
    if errors == [ ] then outcome else error_outcome outcome errors;
}

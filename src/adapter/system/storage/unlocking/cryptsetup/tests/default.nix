{ cymenixos, ... }:
let
  inherit (builtins)
    elemAt
    head
    length
    match
    ;
  inherit (cymenixos)
    authentication
    cardinality
    cost
    port
    ;
  factors_port =
    port {
      adapters = cardinality.optional;
      adapter_cost = cost.activation;
    }
    // {
      key = "system.storage.unlocking.factors.(factor)";
    };
  ports = {
    system.storage.unlocking =
      port {
        adapters = cardinality.optional;
        adapter_cost = cost.installation;
      }
      // {
        factors = factors_port;
      };
  };
  lib = {
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
    optionalString = condition: text: if condition then text else "";
    inherit (cymenixos.packages.lib)
      concatMapStrings
      concatStrings
      escapeShellArg
      unique
      ;
  };
  packages = {
    inherit lib;
    cryptsetup = {
      bin = "/cryptsetup";
      outPath = "/cryptsetup";
    };
    busybox = "/busybox";
    coreutils = "/coreutils";
    device_mapper_rules = "/device-mapper-rules";
    writeShellApplication = program: "/${program.name}\n${program.text}";
  };
  invocation_program = {
    executable =
      arguments: "${arguments.name} ${(head arguments.invocations).program}";
    omission_file = "/dev/step_omissions";
  };
  linux = cymenixos.linux // {
    inherit invocation_program;
  };
  cryptsetup = import ../. {
    cymenixos = cymenixos // {
      inherit ports packages linux;
    };
  };
  identifier = "5f39a1fb-7219-4124-8f2e-f5ee1ed3e2ca";
  referenced_outcome = header_outcome null;
  location_work = reference: { locations = [ (partition_location reference) ]; };
  header_outcome =
    header: reference: received_outcome [ (location_work reference) ] header;
  unlocking_offer = value: {
    path = [ "provider" ];
    entry_names = { };
    inherit value;
  };
  received_outcome =
    unlocking_values: header: policy: recovery:
    cryptsetup.implementation {
      node = { inherit policy recovery; };
      settings = {
        format = {
          version = "luks2";
          cipher = "aes-xts-plain64";
          hash = "sha512";
          key = {
            size = 512;
            derivation = "argon2id";
          };
          identifier = header;
        };
        cipher_modules = [ "xts" ];
        discard_requests = false;
      };
      dependencies.realizations.unlocking = map unlocking_offer unlocking_values;
      dependencies.factors = {
        key.key = {
          origin = "file";
          path = "/luks.key";
          source = "/persist/luks.key";
        };
        phrase.key = {
          origin = "console";
          path = null;
        };
      };
    };
  reference_paths = {
    identifier = "/dev/disk/by-partuuid/${identifier}";
    label = "/dev/disk/by-partlabel/vault";
  };
  partition_location = reference: {
    location = [
      "system"
      "vault"
    ];
    copies = [
      {
        role = "first";
        device.path = reference_paths.${reference};
      }
    ];
  };
  volume_outcome = cryptsetup.implementation {
    node = {
      policy = key_policy;
      recovery = null;
    };
    settings = {
      format = {
        version = "luks2";
        cipher = "aes-xts-plain64";
        hash = "sha512";
        key = {
          size = 512;
          derivation = "argon2id";
        };
        identifier = null;
      };
      cipher_modules = [ "xts" ];
      discard_requests = false;
    };
    dependencies.factors.key.key = {
      origin = "file";
      path = "/luks.key";
      source = "/persist/luks.key";
    };
    dependencies.realizations.unlocking = map unlocking_offer [
      {
        locations = [
          {
            location = [
              "system"
              "disk"
              "vault"
            ];
            copies = [
              {
                role = null;
                device.path = "/dev/mapper/group-vault";
              }
            ];
          }
        ];
      }
    ];
  };
  outcome = referenced_outcome "identifier";
  early_phases = result: (head result.interface.realization.early).phases;
  opening_invocations =
    result: (head (early_phases result).block_device).invocations;
  label_invocations = opening_invocations (
    referenced_outcome "label" key_policy null
  );
  mirror_outcome = cryptsetup.implementation {
    node = {
      policy = key_policy;
      recovery = null;
    };
    settings = {
      format = {
        version = "luks2";
        cipher = "aes-xts-plain64";
        hash = "sha512";
        key = {
          size = 512;
          derivation = "argon2id";
        };
        identifier = null;
      };
      cipher_modules = [ "xts" ];
      discard_requests = false;
    };
    dependencies.factors.key.key = {
      origin = "file";
      path = "/luks.key";
      source = "/persist/luks.key";
    };
    dependencies.realizations.unlocking = map unlocking_offer [
      {
        locations = [
          {
            location = [
              "system"
              "vault"
            ];
            copies = [
              {
                role = "first";
                device.path = "/dev/disk/by-partlabel/first";
              }
              {
                role = "second";
                device.path = "/dev/disk/by-partlabel/second";
              }
            ];
          }
        ];
      }
    ];
  };
  key_policy = authentication.factor "key";
  conjunction = authentication.conjunction [
    key_policy
    (authentication.factor "phrase")
  ];
  invocation_texts = invocation: {
    inherit (invocation) program;
    arguments = map (argument: argument.text) invocation.arguments;
    retry = invocation.retry or null;
  };
  work_texts = work: {
    inherit (work) location stage;
    invocations = map invocation_texts work.invocations;
  };
  phase_texts = phases: {
    devices = map invocation_texts phases.devices;
    block_device = map work_texts phases.block_device;
    completion = map invocation_texts phases.completion;
  };
  lock_texts = {
    program = "/coreutils/bin/mkdir";
    arguments = [
      "--parents"
      "/run/cryptsetup"
    ];
    retry = null;
  };
  device_texts = device: {
    program = "/coreutils/bin/test";
    arguments = [
      "-e"
      device
    ];
    retry = cymenixos.storage.device_retry;
  };
  key_removal_texts = {
    program = "/busybox/bin/busybox";
    arguments = [
      "rm"
      "-f"
      "/run/cymenixos/unlocking.key"
    ];
    retry = null;
  };
  unlock_texts = device: name: {
    program = "/cryptsetup/bin/cryptsetup";
    arguments = [
      "open"
      "--type"
      "luks"
      "--disable-keyring"
      "--key-file"
      "/luks.key"
      device
      name
    ];
    retry = null;
  };
  error_location = entry: { inherit (entry) variant path; };
  phrase_policy = authentication.factor "phrase";
  key_writer = (outcome key_policy null).interface.writer;
  header_writer =
    (header_outcome identifier "identifier" key_policy null).interface.writer;
  phrase_writer = (outcome phrase_policy null).interface.writer;
  writer_presence = pattern: match pattern key_writer.program != null;
  early_invocations =
    policy: recovery: opening_invocations (outcome policy recovery);
in
[
  {
    name = "the writer gives the header the identifier the format states, and none of its own else";
    outcome = map (writer: match ".*--uuid ([0-9a-f-]+) .*" writer.program) [
      header_writer
      key_writer
    ];
    expectation = [
      [ identifier ]
      null
    ];
  }
  {
    name = "the writer encrypts in location with its key file and adds a slot for every key";
    outcome = {
      inherit (key_writer) overhead key_source;
      phrase_source = phrase_writer.key_source;
      encryption = writer_presence (
        ".*cryptsetup reencrypt --encrypt --batch-mode --disable-locks.*"
        + "--reduce-device-size 32M.*--type luks2 --cipher aes-xts-plain64.*"
        + "--pbkdf argon2id --pbkdf-memory 32.*"
      );
      passphrase = writer_presence (
        ".*passphrase_file=\"[$][{]3-[}]\".*"
        + "cryptsetup luksAddKey --batch-mode --disable-locks.*"
        + "--pbkdf argon2id --pbkdf-memory 32.*"
        + "--key-file \"[$]key_file\" .*\"[$]device\" <[(]printf .*"
        + "done < \"[$]passphrase_file\".*"
      );
    };
    expectation = {
      overhead = 33554432;
      key_source = "/persist/luks.key";
      phrase_source = null;
      encryption = true;
      passphrase = true;
    };
  }
  {
    name =
      "the keys of the sealing land in the keyring under the prefix it offers in the channel"
      + " sealed_keys, with no recipient where no card seals";
    outcome = (outcome key_policy null).interface.realization.sealed_keys;
    expectation = [
      {
        keyring_prefix = "cymenixos:sealed:";
        recipients = [ ];
      }
    ];
  }
  {
    name = "an encrypted partition opens as /dev/mapper/<pool>-<partition>, keyed by its location";
    outcome = (outcome key_policy null).interface.devices;
    expectation."system.vault" = [
      {
        path = "/dev/mapper/system-vault";
        firmware_drivers = null;
      }
    ];
  }
  {
    name = "an encrypted volume opens by its location, which the assembly of its subpool precedes";
    outcome = {
      inherit (volume_outcome.interface) devices;
      phases = phase_texts (early_phases volume_outcome);
    };
    expectation = {
      devices."system.disk.vault" = [
        {
          path = "/dev/mapper/system-disk-vault";
          firmware_drivers = null;
        }
      ];
      phases = {
        devices = [ lock_texts ];
        block_device = [
          {
            location = [
              "system"
              "disk"
              "vault"
            ];
            stage = "opening";
            invocations = [
              (device_texts "/dev/mapper/group-vault")
              (unlock_texts "/dev/mapper/group-vault" "system-disk-vault")
            ];
          }
        ];
        completion = [ key_removal_texts ];
      };
    };
  }
  {
    name =
      "the unlocking prepares the directory of locks with the devices, waits for its device,"
      + " opens it, and forgets its key at the completion";
    outcome = phase_texts (early_phases (outcome key_policy null));
    expectation = {
      devices = [ lock_texts ];
      block_device = [
        {
          location = [
            "system"
            "vault"
          ];
          stage = "opening";
          invocations = [
            (device_texts "/dev/disk/by-partuuid/${identifier}")
            (unlock_texts "/dev/disk/by-partuuid/${identifier}" "system-vault")
          ];
        }
      ];
      completion = [ key_removal_texts ];
    };
  }
  {
    name = "an unlocking without encrypted locations opens nothing and forgets no key";
    outcome =
      phase_texts
        (head (received_outcome [ ] null key_policy null).interface.realization.early)
        .phases;
    expectation = {
      devices = [ lock_texts ];
      block_device = [ ];
      completion = [ ];
    };
  }
  {
    name = "the factors of the policy come first, those of the recovery after";
    outcome =
      (elemAt (early_invocations key_policy (authentication.factor "phrase")) 1)
      .program;
    expectation = "unlock-system-vault /cryptsetup/bin/cryptsetup";
  }
  {
    name = "a single factor with a key file opens the partition with that file";
    outcome = map (
      argument: argument.text
    ) (elemAt (early_invocations key_policy null) 1).arguments;
    expectation = [
      "open"
      "--type"
      "luks"
      "--disable-keyring"
      "--key-file"
      "/luks.key"
      "/dev/disk/by-partuuid/${identifier}"
      "system-vault"
    ];
  }
  {
    name = "a copy opens through the device its provider states, such as its label";
    outcome = map (argument: argument.text) (elemAt label_invocations 1).arguments;
    expectation = [
      "open"
      "--type"
      "luks"
      "--disable-keyring"
      "--key-file"
      "/luks.key"
      "/dev/disk/by-partlabel/vault"
      "system-vault"
    ];
  }
  {
    name = "a factor that is no entry of the factors is an entry absence";
    outcome = (outcome (authentication.factor "token") null).errors;
    expectation = [
      {
        variant = "entry_absence";
        path = [
          "policy"
          "factor"
        ];
        key = "system.storage.unlocking.factors.(factor)";
        entry_name = "token";
      }
    ];
  }
  {
    name = "the devices receive the rules of the device mapper";
    outcome = head (outcome key_policy null).interface.realization.devices;
    expectation.rules.derivations = [ "/device-mapper-rules" ];
  }
  {
    name = "cryptsetup offers seven channels of linux";
    outcome = {
      inherit (cryptsetup) realizations kernel_interfaces;
    };
    expectation = {
      realizations = [
        "drivers"
        "root"
        "early"
        "devices"
        "sealed_keys"
        "probes"
        "emulation"
      ];
      kernel_interfaces = [ "linux" ];
    };
  }
  {
    name = "a conjunction is a policy cryptsetup cannot realize";
    outcome = map error_location (outcome conjunction null).errors;
    expectation = [
      {
        variant = "type_mismatch";
        path = [ "policy" ];
      }
    ];
  }
  {
    name = "the creation of an encrypted partition formats it with its key and adds a passphrase";
    outcome =
      let
        inherit ((referenced_outcome "identifier" key_policy null).interface)
          installation
          ;
        format_pattern = ".*luksFormat --batch-mode.*--pbkdf argon2id --pbkdf-memory 32.*";
        slot_pattern = ".*luksAddKey --batch-mode.*--pbkdf argon2id .*";
      in
      {
        format = match format_pattern installation.creation != null;
        slot = match slot_pattern installation.creation != null;
        inherit (installation) key_source;
      };
    expectation = {
      format = true;
      slot = true;
      key_source = "/persist/luks.key";
    };
  }
  {
    name =
      "the probe reports every plaintext file system as a migration and names no format, "
      + "so the installer decides from the shrinkage of the file system";
    outcome =
      let
        inherit (cymenixos.packages.lib) hasInfix;
        probe =
          (header_outcome identifier "identifier" key_policy null)
          .interface.installation.probe;
      in
      {
        usage = hasInfix "--usages filesystem" probe;
        format = hasInfix "ext4" probe || hasInfix "btrfs" probe;
      };
    expectation = {
      usage = true;
      format = false;
    };
  }
  {
    name =
      "the probe tests the whole passphrase file and then every line of it as a key of its own,"
      + " so a header that one card of the file opens agrees";
    outcome =
      let
        inherit ((outcome key_policy null).interface) installation;
        line_pattern =
          ".*while IFS= read -r key.*--test-passphrase"
          + " --key-file <[(]printf '%s' \"[$]key\"[)].*";
      in
      {
        file =
          match ".*--test-passphrase --key-file \"[$]key_file\".*" installation.probe
          != null;
        lines = match line_pattern installation.probe != null;
      };
    expectation = {
      file = true;
      lines = true;
    };
  }
  {
    name = "the probe of an encrypted partition with an identifier compares its header";
    outcome =
      let
        result = header_outcome identifier "identifier" key_policy null;
        identifier_pattern = ".*luksUUID.*!= \"${identifier}\".*";
      in
      match identifier_pattern result.interface.installation.probe != null;
    expectation = true;
  }
  {
    name = "a card alone or in a disjunction is a mismatch at its policy, not a crash";
    outcome =
      let
        card_outcome =
          policy:
          cryptsetup.implementation {
            node = {
              inherit policy;
              recovery = null;
            };
            settings = {
              format = {
                version = "luks2";
                cipher = "aes-xts-plain64";
                hash = "sha512";
                key = {
                  size = 512;
                  derivation = "argon2id";
                };
                identifier = null;
              };
              cipher_modules = [ "xts" ];
              discard_requests = false;
            };
            dependencies.factors = {
              card.key = {
                origin = "card";
                path = null;
                relying_party = "cymenixos";
                salt = "salt";
              };
              key.key = {
                origin = "file";
                path = "/luks.key";
                source = "/persist/luks.key";
              };
            };
            dependencies.realizations.unlocking = map unlocking_offer [
              { locations = [ (partition_location "identifier") ]; }
            ];
          };
        card_policy = authentication.factor "card";
        disjunction = authentication.disjunction [
          key_policy
          card_policy
        ];
        policy_errors = policy: map error_location (card_outcome policy).errors;
      in
      map policy_errors [
        card_policy
        disjunction
      ];
    expectation = [
      [
        {
          variant = "type_mismatch";
          path = [ "policy" ];
        }
      ]
      [
        {
          variant = "type_mismatch";
          path = [ "policy" ];
        }
      ]
    ];
  }
  {
    name = "a partition with two copies waits for both once and opens those that are there";
    outcome =
      let
        invocations = opening_invocations mirror_outcome;
        waiting = head invocations;
        opening = elemAt (elemAt invocations 1).arguments 2;
        absence_pattern = ".*[[] ! -e /dev/disk/by-partlabel/second []] [|][|] .*";
      in
      {
        invocation_count = length invocations;
        waiting_arguments = map (argument: argument.text) waiting.arguments;
        absence_test = match absence_pattern opening.text != null;
      };
    expectation = {
      invocation_count = 2;
      waiting_arguments = [
        "system.vault"
        "/dev/disk/by-partlabel/first"
        "/dev/disk/by-partlabel/second"
      ];
      absence_test = true;
    };
  }
  {
    name = "a copy on a further disk opens under a name no volume below the partition shares";
    outcome = mirror_outcome.interface.devices."system.vault";
    expectation = [
      {
        path = "/dev/mapper/system-vault";
        firmware_drivers = null;
      }
      {
        path = "/dev/mapper/system-vault--second";
        firmware_drivers = null;
      }
    ];
  }
  {
    name =
      "an installation opens without the keyring, tries every line of a passphrase file as a key"
      + " of its own, and the growth resizes without a key";
    outcome =
      let
        inherit ((outcome key_policy null).interface) installation;
        line_pattern = ".*while IFS= read -r key.*--key-file <[(]printf '%s' \"[$]key\"[)].*";
      in
      {
        opening =
          match ".*opening_arguments=[(]--disable-keyring[)].*" installation.opening
          != null;
        lines = match line_pattern installation.opening != null;
        growth =
          match ".*cryptsetup resize .*\"[$]name\".*" installation.growth != null;
      };
    expectation = {
      opening = true;
      lines = true;
      growth = true;
    };
  }
  {
    name =
      "a passphrase with a card and the firmware asks the card through its assertion, mixes in"
      + " the digest of the firmware, opens the locations in an image of its own as well, and"
      + " hands the key of the sealing of the card that opened them to the keyring";
    outcome =
      let
        platform_cryptsetup = import ../. {
          cymenixos = cymenixos // {
            inherit ports linux;
          };
        };
        result = platform_cryptsetup.implementation {
          node = {
            policy = authentication.conjunction [
              (authentication.factor "phrase")
              (authentication.factor "card")
              (authentication.factor "flash")
            ];
            recovery = null;
          };
          settings = {
            format = {
              version = "luks2";
              cipher = "aes-xts-plain64";
              hash = "sha512";
              key = {
                size = 512;
                derivation = "argon2id";
              };
              identifier = null;
            };
            cipher_modules = [ "xts" ];
            discard_requests = false;
          };
          dependencies.factors = {
            phrase.key = {
              origin = "console";
              path = null;
            };
            card = {
              key = {
                origin = "card";
                path = null;
                relying_party = "nani";
                salt = "salt";
                sealing = {
                  salt = "sealing";
                  recipients = {
                    matcha = "age1matcha";
                    sequwitie = "age1sequwitie";
                  };
                };
                modules = [ "usbhid" ];
              };
              assertion = {
                challenge = "nani salt sealing\n";
                text = "card_secrets() {\n  :\n}\n";
                contents = [ "/libfido2/bin/fido2-assert" ];
                programs = [ "/early/bin/fido2-assert" ];
              };
              kernel.options = [ "HIDRAW" ];
            };
            flash = {
              key = {
                origin = "firmware";
                path = null;
                source = "/dev/mtd0";
                measurement = "sha256sum < \"$1\"\n";
                modules = [ "spi_intel_pci" ];
              };
              kernel.options = [ "MTD" ];
            };
          };
          dependencies.realizations.unlocking = map unlocking_offer [
            { locations = [ (partition_location "identifier") ]; }
          ];
        };
        early = result.interface.early_opening;
        initramfs = head result.interface.realization.early;
        inherit (result.interface.realization) root sealed_keys;
        unlock_text = builtins.toJSON initramfs.phases.block_device;
      in
      {
        errors = result.errors or [ ];
        modules = initramfs.modules.start;
        contents = map baseNameOf initramfs.contents;
        firmware =
          match (
            ".*firmware_measurement[(][)] [(].*sha256sum < \"[$]1\".*"
            + "firmware_digest=[$][(]firmware_measurement '?/dev/mtd0'? .*"
            + "if \\[ -z \"[$]firmware_digest\" ].*"
          ) early.text != null;
        challenge =
          match (
            ".*firmware_digest=.*printf '%s' 'nani salt sealing\n' [|].*firmware:%s.*"
            + "> /run/unlocker.challenge.part.*"
            + "mv /run/unlocker.challenge.part /run/unlocker.challenge.*"
          ) early.text != null;
        derivation =
          match (
            ".*read -r secret sealing_secret.*"
            + "printf '%s:%s:%s.n' \"[$]unlocking_key\" \"[$]fingerprint\" \"[$]sealing_key\".*"
          ) early.text != null;
        handing =
          match ".*hand_sealing_key \"[$]candidate\" \"[$]1/run/cymenixos/sealing\".*" early.text
          != null;
        retention =
          match (
            ".*sealing_key_retention.*keyctl padd user .*cymenixos:sealed:.*"
            + "/run/cymenixos/sealing/.*sealing_key_retention .*"
          ) unlock_text != null;
        volume_key_removal =
          match (
            ".*rm -f /run/cymenixos/volume.key ..?/run/cymenixos/volume/"
            + "[$]identifier.key.*"
          ) unlock_text != null;
        directory_removal =
          match ".*rm -rf /run/cymenixos/volume[^/].*" unlock_text != null;
        inherit sealed_keys;
        removal =
          map (invocation: baseNameOf invocation.program)
            (head root).phases.completion;
        sealing = map (
          card: card.sealing
        ) result.interface.installation.enrollment.cards;
        opening =
          match ".*open_locations[(][)].*card_keys \"[$]phrase\".*" early.text != null;
        programs = map baseNameOf early.programs;
        kernel = builtins.filter (
          option: option == "HIDRAW" || option == "MTD"
        ) early.kernel.options;
        enrollment =
          let
            inherit (result.interface.installation) enrollment;
          in
          {
            inherit (enrollment.firmware) source;
            measurement =
              match ".*-firmware-measurement" enrollment.firmware.measurement != null;
            removal = baseNameOf enrollment.removal;
          };
      };
    expectation = {
      errors = [ ];
      modules = [
        "dm_mod"
        "dm_crypt"
        "xts"
        "usbhid"
        "spi_intel_pci"
      ];
      contents = [
        "cryptsetup"
        "keyctl"
        "fido2-assert"
      ];
      firmware = true;
      challenge = true;
      derivation = true;
      handing = true;
      retention = true;
      volume_key_removal = true;
      directory_removal = false;
      sealed_keys = [
        {
          keyring_prefix = "cymenixos:sealed:";
          recipients = [
            "age1matcha"
            "age1sequwitie"
          ];
        }
      ];
      removal = [ "sealing-key-removal" ];
      sealing = [ { salt = "sealing"; } ];
      opening = true;
      programs = [
        "cryptsetup"
        "fido2-assert"
      ];
      kernel = [
        "HIDRAW"
        "MTD"
      ];
      enrollment = {
        source = "/dev/mtd0";
        measurement = true;
        removal = "luks-removal";
      };
    };
  }
]

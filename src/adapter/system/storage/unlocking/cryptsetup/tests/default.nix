{ cymenixos, ... }:
let
  inherit (builtins) elemAt head match;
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
  receiver = port {
    adapters = cardinality.optional;
    adapter_cost = cost.reboot;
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
    flavors = {
      startup = {
        initramfs = receiver;
        kernel = receiver;
      };
      base.hierarchy = receiver;
      hardware.devices = receiver;
    };
  };
  lib = {
    optional = condition: element: if condition then [ element ] else [ ];
    optionals = condition: elements: if condition then elements else [ ];
    optionalString = condition: text: if condition then text else "";
  };
  packages = {
    inherit lib;
    cryptsetup = {
      bin = "/cryptsetup";
      outPath = "/cryptsetup";
    };
    coreutils = "/coreutils";
    device_mapper_rules = "/device-mapper-rules";
    writeShellApplication = program: "/${program.name}\n${program.text}";
  };
  plan_file.executable = name: plan: "${name} ${(head plan.steps).name}";
  cryptsetup = import ../. {
    cymenixos = cymenixos // {
      inherit ports packages plan_file;
    };
  };
  identifier = "5f39a1fb-7219-4124-8f2e-f5ee1ed3e2ca";
  referenced_outcome = header_outcome null;
  header_outcome =
    header: reference: policy: recovery:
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
        discard_requests = "refusal";
      };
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
      contributions = [ { places = [ (partition_place reference) ]; } ];
    };
  reference_paths = {
    identifier = "/dev/disk/by-partuuid/${identifier}";
    label = "/dev/disk/by-partlabel/vault";
  };
  partition_place = reference: {
    place = [
      "system"
      "vault"
    ];
    copies = [
      {
        role = "first";
        device = {
          path = reference_paths.${reference};
          step = null;
        };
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
      discard_requests = "refusal";
    };
    dependencies.factors.key.key = {
      origin = "file";
      path = "/luks.key";
      source = "/persist/luks.key";
    };
    contributions = [
      {
        places = [
          {
            place = [
              "system"
              "disk"
              "vault"
            ];
            copies = [
              {
                role = null;
                device = {
                  path = "/dev/mapper/group-vault";
                  step = "subpool system.disk";
                };
              }
            ];
          }
        ];
      }
    ];
  };
  outcome = referenced_outcome "identifier";
  label_steps =
    (elemAt (referenced_outcome "label" key_policy null).contributions 2)
    .value.steps.block_device;
  key_policy = authentication.factor "key";
  conjunction = authentication.conjunction [
    key_policy
    (authentication.factor "phrase")
  ];
  step_order = step: {
    inherit (step) name;
    predecessors = step.predecessors or [ ];
  };
  error_place = entry: { inherit (entry) variant path; };
  phrase_policy = authentication.factor "phrase";
  key_writer = (outcome key_policy null).interface.writer;
  header_writer =
    (header_outcome identifier "identifier" key_policy null).interface.writer;
  phrase_writer = (outcome phrase_policy null).interface.writer;
  writer_presence = pattern: match pattern key_writer.program != null;
  early_steps =
    policy: recovery:
    (elemAt (outcome policy recovery).contributions 2).value.steps.block_device;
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
    name = "the writer encrypts in place with its key file and adds a slot for every key";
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
    name = "an encrypted partition opens as /dev/mapper/<pool>-<partition>, keyed by its place";
    outcome = (outcome key_policy null).interface.devices;
    expectation."system.vault" = [
      {
        path = "/dev/mapper/system-vault";
        step = "unlocking system-vault";
        firmware_drivers = null;
      }
    ];
  }
  {
    name = "an encrypted volume opens by its place after the step of its subpool";
    outcome = {
      inherit (volume_outcome.interface) devices;
      steps = map step_order (elemAt volume_outcome.contributions 2)
      .value.steps.block_device;
    };
    expectation = {
      devices."system.disk.vault" = [
        {
          path = "/dev/mapper/system-disk-vault";
          step = "unlocking system-disk-vault";
          firmware_drivers = null;
        }
      ];
      steps = [
        {
          name = "unlocking locks";
          predecessors = [ ];
        }
        {
          name = "unlocking system-disk-vault device";
          predecessors = [
            "modules"
            "device_preparation"
            "console"
            "subpool system.disk"
          ];
        }
        {
          name = "unlocking system-disk-vault";
          predecessors = [
            "unlocking system-disk-vault device"
            "unlocking locks"
          ];
        }
        {
          name = "unlocking key removal";
          predecessors = [ "unlocking system-disk-vault" ];
        }
      ];
    };
  }
  {
    name = "the unlocking waits for its device and the directory of locks, then forgets its key";
    outcome = map step_order (early_steps key_policy null);
    expectation = [
      {
        name = "unlocking locks";
        predecessors = [ ];
      }
      {
        name = "unlocking system-vault device";
        predecessors = [
          "modules"
          "device_preparation"
          "console"
        ];
      }
      {
        name = "unlocking system-vault";
        predecessors = [
          "unlocking system-vault device"
          "unlocking locks"
        ];
      }
      {
        name = "unlocking key removal";
        predecessors = [ "unlocking system-vault" ];
      }
    ];
  }
  {
    name = "the factors of the policy come first, those of the recovery after";
    outcome =
      (elemAt (early_steps key_policy (authentication.factor "phrase")) 2)
      .invocation.program;
    expectation = "unlock-system-vault key";
  }
  {
    name = "a single factor with a key file opens the partition with that file";
    outcome =
      map (argument: argument.text)
        (elemAt (early_steps key_policy null) 2).invocation.arguments;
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
    name = "a copy opens through the device its contributor states, such as its label";
    outcome =
      map (argument: argument.text)
        (elemAt label_steps 2).invocation.arguments;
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
    outcome = (elemAt (outcome key_policy null).contributions 3).value;
    expectation.rules.derivations = [ "/device-mapper-rules" ];
  }
  {
    name = "a conjunction is a policy cryptsetup cannot realize";
    outcome = map error_place (outcome conjunction null).errors;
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
              discard_requests = "refusal";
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
            contributions = [ { places = [ (partition_place "identifier") ]; } ];
          };
        card_policy = authentication.factor "card";
        disjunction = authentication.disjunction [
          key_policy
          card_policy
        ];
        policy_errors = policy: map error_place (card_outcome policy).errors;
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
    name = "a copy on a further disk opens under a name no volume below the partition shares";
    outcome =
      (cryptsetup.implementation {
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
          discard_requests = "refusal";
        };
        dependencies.factors.key.key = {
          origin = "file";
          path = "/luks.key";
          source = "/persist/luks.key";
        };
        contributions = [
          {
            places = [
              {
                place = [
                  "system"
                  "vault"
                ];
                copies = [
                  {
                    role = "first";
                    device = {
                      path = "/dev/disk/by-partlabel/first";
                      step = null;
                    };
                  }
                  {
                    role = "second";
                    device = {
                      path = "/dev/disk/by-partlabel/second";
                      step = null;
                    };
                  }
                ];
              }
            ];
          }
        ];
      }).interface.devices."system.vault";
    expectation = [
      {
        path = "/dev/mapper/system-vault";
        step = "unlocking system-vault";
        firmware_drivers = null;
      }
      {
        path = "/dev/mapper/system-vault--second";
        step = "unlocking system-vault";
        firmware_drivers = null;
      }
    ];
  }
  {
    name = "an installation opens without the keyring, so the growth resizes without a key";
    outcome =
      let
        inherit ((outcome key_policy null).interface) installation;
      in
      {
        opening =
          match ".*cryptsetup open --type luks [\\]\n *--disable-keyring .*" installation.opening
          != null;
        growth =
          match ".*cryptsetup resize .*\"[$]name\".*" installation.growth != null;
      };
    expectation = {
      opening = true;
      growth = true;
    };
  }
]

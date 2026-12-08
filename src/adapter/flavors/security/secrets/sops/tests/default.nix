{ cymenixos, ... }:
let
  inherit (builtins)
    head
    match
    parseDrvName
    readFile
    split
    ;
  inherit (cymenixos) filling type;
  sops = cymenixos.tree.nodes."flavors/security/secrets".adapters.sops;
  errors =
    value:
    map (settings_error: settings_error.variant) (
      type.errors {
        type = sops.settings;
        inherit value;
      }
    );
  stated = {
    encrypted_file = "/etc/secrets.yaml";
    identities.decryption = "/var/lib/age.txt";
    prerequisites = [ "mount" ];
  };
  filled = filling {
    type = sops.settings;
    value = stated;
  };
  yielded = sops.implementation {
    node.files = [
      {
        name = "mail/password";
        owner = null;
        mode = "0400";
      }
      {
        name = "token";
        owner = "alice";
        mode = "0440";
      }
    ];
    settings = filled;
    contributions = [ ];
  };
  hierarchy = (head yielded.contributions).value;
  store_name = text: head (match "/nix/store/[a-z0-9]{32}-(.*)" text);
  step_name = step: step.name;
  step_predecessors = step: step.predecessors;
  argument_text = argument: argument.text;
  step_arguments = step: map argument_text step.invocation.arguments;
  preparation = head hierarchy.steps.preparation;
  transition = head hierarchy.steps.transition;
  program_name = program: (parseDrvName (store_name "${program}")).name;
  provisioned_filled = filling {
    type = sops.settings;
    value = stated // {
      provisions = [
        {
          name = "identities/age";
          encrypted_file = "/etc/identities/age.age";
          path = "/persist/age.txt";
          owner = "alice";
        }
      ];
    };
  };
  provisioned_hierarchy =
    identity:
    (head
      (sops.implementation {
        node.files = [ ];
        settings = provisioned_filled // {
          provisioning_identity = identity;
        };
        contributions = [ ];
      }).contributions
    ).value;
  card_step = head (provisioned_hierarchy null).steps.provisioning;
  ownership_step = head (provisioned_hierarchy null).steps.transition;
  test_step = head (provisioned_hierarchy "/run/test_identity.txt")
    .steps.provisioning;
in
[
  {
    name = "sops provisions nothing by default";
    outcome = {
      inherit (filled) provisions provisioning_identity;
      provisioning = hierarchy.steps.provisioning;
    };
    expectation = {
      provisions = [ ];
      provisioning_identity = null;
      provisioning = [ ];
    };
  }
  {
    name = "a provision of sops is a step of the plan boot before the activation";
    outcome = {
      name = step_name card_step;
      predecessors = step_predecessors card_step;
      arguments = step_arguments card_step;
      program = program_name card_step.invocation.program;
    };
    expectation = {
      name = "provision identities/age";
      predecessors = [ "runtime" ];
      arguments = [
        "/etc/identities/age.age"
        "/persist/age.txt"
        "0400"
      ];
      program = "provision_secret/bin/provision_secret";
    };
  }
  {
    name = "a provision of an account receives its owner at every activation";
    outcome = {
      name = step_name ownership_step;
      arguments = step_arguments ownership_step;
      predecessors = step_predecessors ownership_step;
    };
    expectation = {
      name = "ownership identities/age";
      arguments = [
        "alice"
        "/persist/age.txt"
      ];
      predecessors = [ "activation" ];
    };
  }
  {
    name = "a provision decrypts with the card unless a file of identities replaces it";
    outcome = {
      card = card_step.invocation.environment or { };
      test = test_step.invocation.environment;
    };
    expectation = {
      card = { };
      test.PROVISIONING_IDENTITY_FILE = "/run/test_identity.txt";
    };
  }
  {
    name = "sops takes no identity of the remote shell by default";
    outcome = filled.identities.remote_shell;
    expectation = null;
  }
  {
    name = "sops with an encrypted file and the identity of the decryption conforms";
    outcome = errors stated;
    expectation = [ ];
  }
  {
    name = "sops without its encrypted file misses a field";
    outcome = errors { identities.decryption = "/var/lib/age.txt"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "sops without the identity of the decryption misses a field";
    outcome = errors { encrypted_file = "/etc/secrets.yaml"; };
    expectation = [ "field_absence" ];
  }
  {
    name = "sops contributes to the hierarchy alone";
    outcome = map (contribution: contribution.receiver.key) yielded.contributions;
    expectation = [ "flavors.(flavor).base.hierarchy" ];
  }
  {
    name = "a secret of root is decrypted in the preparation of the runtime";
    outcome = {
      name = step_name preparation;
      predecessors = step_predecessors preparation;
    };
    expectation = {
      name = "secret mail/password";
      predecessors = [
        "runtime"
        "mount"
      ];
    };
  }
  {
    name = "a secret of an account is decrypted in the transition of the activation";
    outcome = {
      name = step_name transition;
      predecessors = step_predecessors transition;
    };
    expectation = {
      name = "secret token";
      predecessors = [
        "activation"
        "mount"
      ];
    };
  }
  {
    name =
      "the decryption names the file, the path, the destination,"
      + " the owner by its identifier and the mode";
    outcome = step_arguments preparation;
    expectation = [
      "/etc/secrets.yaml"
      "[\"mail\"][\"password\"]"
      "/run/secrets/mail/password"
      "0:0"
      "0400"
    ];
  }
  {
    name = "the decryption reads its age key from the identity of the decryption";
    outcome = preparation.invocation.environment;
    expectation.SOPS_AGE_KEY_FILE = "/var/lib/age.txt";
  }
  {
    name = "sops hands the hierarchy its programs and the key setup";
    outcome = map program_name hierarchy.programs;
    expectation = [
      "sops"
      "age"
      "ssh-to-age"
      "sops-key-setup"
    ];
  }
  {
    name = "the key setup writes the key of age readable by its account alone";
    outcome = head (split "\n" (readFile ../key_setup.sh));
    expectation = "umask 0077";
  }
]

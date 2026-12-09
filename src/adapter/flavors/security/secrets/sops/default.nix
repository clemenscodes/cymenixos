{ cymenixos, ... }:
let
  inherit (builtins)
    filter
    isString
    readFile
    split
    ;
  inherit (cymenixos.packages)
    age
    age-plugin-yubikey
    card_pinentry
    coreutils
    gnugrep
    gnused
    lib
    rage
    sops
    ssh-to-age
    writeShellApplication
    ;
  inherit (lib) concatMapStrings optional optionalAttrs;
  inherit (cymenixos)
    adapter
    contribution
    ports
    process
    structure
    type
    ;
  inherit (cymenixos.linux.structures.secrets) identities;
  secrets_directory = "/run/secrets";
  decryption_program = writeShellApplication {
    name = "decrypt_secret";
    runtimeInputs = [
      sops
      ssh-to-age
      coreutils
    ];
    text = readFile ./decryption.sh;
  };
  provisioning_program = writeShellApplication {
    name = "provision_secret";
    runtimeInputs = [
      age-plugin-yubikey
      coreutils
      gnugrep
      gnused
      rage
    ];
    text = ''
      export PINENTRY_PROGRAM=${card_pinentry}/bin/card-pinentry
    ''
    + readFile ./provisioning.sh;
  };
  provision = structure "sops provision" {
    name = structure.field type.text { };
    encrypted_file = structure.field type.text { };
    path = structure.field type.text { };
    owner = structure.field type.text { default = "0:0"; };
    mode = structure.field type.text { default = "0400"; };
  };
  key_setup_program = writeShellApplication {
    name = "sops-key-setup";
    runtimeInputs = [
      coreutils
      ssh-to-age
      age
    ];
    text = readFile ./key_setup.sh;
  };
  segments = secret: filter isString (split "/" secret.name);
  extraction_segment = segment: "[\"${segment}\"]";
  extraction = secret: concatMapStrings extraction_segment (segments secret);
  destination = secret: "${secrets_directory}/${secret.name}";
  machine_ownership = secret: secret.owner == null;
  account_ownership = secret: secret.owner != null;
  owner_name = secret: if machine_ownership secret then "0:0" else secret.owner;
in
adapter {
  port = ports.flavors.security.secrets;
  name = "sops";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "sops" {
    encrypted_file = structure.field type.text { };
    identities = structure.field identities { };
    prerequisites = structure.list_field type.text;
    provisions = structure.list_field provision;
    provisioning_identity = structure.field (type.option type.text) {
      default = null;
    };
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (settings)
        encrypted_file
        prerequisites
        provisions
        provisioning_identity
        ;
      inherit (settings.identities) decryption remote_shell;
      key_arguments = optional (remote_shell != null) remote_shell;
      decryption_arguments =
        secret:
        [
          encrypted_file
          (extraction secret)
          (destination secret)
          (owner_name secret)
          secret.mode
        ]
        ++ key_arguments;
      decryption_invocation =
        secret:
        process.invocation "${decryption_program}/bin/decrypt_secret" (
          decryption_arguments secret
        )
        // {
          environment.SOPS_AGE_KEY_FILE = decryption;
        };
      decryption_step =
        predecessors: secret:
        process.step "secret ${secret.name}" (decryption_invocation secret) {
          predecessors = predecessors ++ prerequisites;
        };
      root_secrets = filter machine_ownership node.files;
      runtime_decryption = decryption_step [ "runtime" ];
      activation_decryption = decryption_step [ "activation" ];
      account_secrets = filter account_ownership node.files;
      provisioning_environment = optionalAttrs (provisioning_identity != null) {
        PROVISIONING_IDENTITY_FILE = provisioning_identity;
      };
      provisioning_step =
        stated:
        let
          stated_invocation =
            process.invocation "${provisioning_program}/bin/provision_secret" [
              stated.encrypted_file
              stated.path
              stated.mode
            ]
            // {
              environment = provisioning_environment;
            };
        in
        process.step "provision ${stated.name}" stated_invocation {
          predecessors = [ "runtime" ];
        };
      account_provision = stated: stated.owner != "0:0";
      ownership_step =
        stated:
        process.step "ownership ${stated.name}"
          (process.invocation "${coreutils}/bin/chown" [
            stated.owner
            stated.path
          ])
          {
            predecessors = [ "activation" ];
          };
      ownership_steps = map ownership_step (filter account_provision provisions);
    in
    {
      contributions = [
        (contribution ports.flavors.base.hierarchy {
          programs = [
            sops
            age
            ssh-to-age
            key_setup_program
          ];
          steps = {
            preparation = map runtime_decryption root_secrets;
            transition = map activation_decryption account_secrets ++ ownership_steps;
            provisioning = map provisioning_step provisions;
          };
        })
      ];
    };
}

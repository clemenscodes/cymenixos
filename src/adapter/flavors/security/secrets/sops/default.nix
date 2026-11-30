{
  core,
  platform,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    filter
    isString
    readFile
    split
    ;
  inherit (packages)
    age
    coreutils
    lib
    sops
    ssh-to-age
    writeShellApplication
    ;
  inherit (lib) concatMapStrings optional;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (core) process;
  inherit (platform.structures.secrets) identities;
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
  owner_name = secret: if machine_ownership secret then "root" else secret.owner;
in
adapter {
  port = ports.flavors.security.secrets;
  name = "sops";
  receivers = [ ports.flavors.base.hierarchy ];
  settings = structure "sops" {
    encrypted_file = structure.field type.text { };
    identities = structure.field identities { };
    prerequisites = structure.list_field type.text;
  };
  implementation =
    {
      node,
      settings,
      ...
    }:
    let
      inherit (settings) encrypted_file prerequisites;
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
            transition = map activation_decryption account_secrets;
          };
        })
      ];
    };
}

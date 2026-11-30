{
  core,
  platform,
  ports,
  packages,
  account_home,
  ...
}:
let
  inherit (builtins)
    filter
    isString
    replaceStrings
    split
    ;
  inherit (packages)
    age
    coreutils
    lib
    sops
    writeShellApplication
    ;
  inherit (lib) concatMapStrings optionalAttrs toLower;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (core) process;
  inherit (platform.structures.secrets) identities;
  key_program = writeShellApplication {
    name = "age_key";
    runtimeInputs = [
      age
      coreutils
    ];
    text = ''
      key_file="$1"
      if [ ! -f "$key_file" ]; then
        echo "generating the age key $key_file"
        mkdir --parents "$(dirname "$key_file")"
        age-keygen --output "$key_file"
      fi
    '';
  };
  decryption_program = writeShellApplication {
    name = "decrypt_account_secret";
    runtimeInputs = [
      sops
      coreutils
    ];
    text = ''
      encrypted_file="$1"
      extraction="$2"
      destination="$3"
      temporary_destination="$destination.decryption"
      mkdir --parents "$(dirname "$destination")"
      rm --force "$temporary_destination"
      umask 0277
      sops --decrypt --extract "$extraction" \
        --output "$temporary_destination" "$encrypted_file"
      mv --force "$temporary_destination" "$destination"
    '';
  };
  decryption_path = "${decryption_program}/bin/decrypt_account_secret";
  extraction_segment = segment: "[\"${segment}\"]";
  extraction =
    name:
    let
      segments = filter isString (split "/" name);
    in
    concatMapStrings extraction_segment segments;
  key_step_name = "age_key";
  name_characters = [
    "/"
    "@"
    "."
    "-"
  ];
  name_replacements = [
    "_"
    "_"
    "_"
    "_"
  ];
  decryption_step_name =
    name:
    let
      snake_name = replaceStrings name_characters name_replacements name;
    in
    "secret_${toLower snake_name}";
  persistent_directories = [
    ".config/sops"
    ".config/sops-nix"
  ];
in
adapter {
  port = ports.flavors.applications.secrets;
  name = "sops";
  receivers = [ ports.preferences ];
  settings = structure "sops" {
    encrypted_file = field type.text { };
    identities = field identities { };
    directory = field type.text { default = ".config/sops-nix/secrets"; };
  };
  implementation =
    {
      node,
      settings,
      entries,
      ...
    }:
    let
      inherit (settings) directory encrypted_file;
      home = account_home entries.user;
      home_path = path: "${home}/${path}";
      inherit (settings.identities) decryption remote_shell;
      age_key_file = home_path decryption;
      ssh_key_presence = remote_shell != null;
      ssh_key_environment = optionalAttrs ssh_key_presence {
        SOPS_AGE_SSH_PRIVATE_KEY_FILE = home_path remote_shell;
      };
      key_environment = {
        SOPS_AGE_KEY_FILE = age_key_file;
      }
      // ssh_key_environment;
      key_invocation = process.invocation "${key_program}/bin/age_key" [
        age_key_file
      ];
      key_step = process.step key_step_name key_invocation { };
      decryption_invocation =
        name:
        let
          invocation = process.invocation decryption_path [
            encrypted_file
            (extraction name)
            (home_path "${directory}/${name}")
          ];
        in
        invocation // { environment = key_environment; };
      decryption_step =
        name:
        process.step (decryption_step_name name) (decryption_invocation name) {
          predecessors = [ key_step_name ];
        };
    in
    {
      interface = { inherit directory; };
      contributions = [
        (contribution ports.preferences {
          activation.steps = [ key_step ] ++ map decryption_step node.names;
          persistence.directories = persistent_directories;
        })
      ];
    };
}

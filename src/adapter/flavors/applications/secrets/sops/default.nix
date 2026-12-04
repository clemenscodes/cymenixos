{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    process
    structure
    type
    ;
  inherit (builtins)
    filter
    isString
    replaceStrings
    split
    substring
    ;
  inherit (packages)
    age
    coreutils
    lib
    sops
    writeShellApplication
    ;
  inherit (lib)
    concatMapStrings
    optional
    optionalAttrs
    toLower
    ;
  inherit (structure) field;
  inherit (cymenixos.linux.structures.secrets) identities;
  key_program = writeShellApplication {
    name = "age_key";
    runtimeInputs = [
      age
      coreutils
    ];
    text = ''
      key_file="$1"
      if [ ! -f "$key_file" ]; then
        mkdir --parents "$(dirname "$key_file")"
        age-keygen --output "$key_file"
        echo "age_key: created $key_file"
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
  directory_program = writeShellApplication {
    name = "secret_directory";
    runtimeInputs = [ coreutils ];
    text = ''
      directory="$1"
      if [ -L "$directory" ] || { [ -e "$directory" ] && [ ! -d "$directory" ]; }; then
        rm --force "$directory"
      fi
      mkdir --parents "$directory"
    '';
  };
  directory_step_name = "secret_directory";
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
      identity_path =
        path: if substring 0 1 path == "/" then path else home_path path;
      inherit (settings.identities) decryption remote_shell;
      age_key_file = identity_path decryption;
      ssh_key_presence = remote_shell != null;
      ssh_key_environment = optionalAttrs ssh_key_presence {
        SOPS_AGE_SSH_PRIVATE_KEY_FILE = identity_path remote_shell;
      };
      key_environment = {
        SOPS_AGE_KEY_FILE = age_key_file;
      }
      // ssh_key_environment;
      key_invocation = process.invocation "${key_program}/bin/age_key" [
        age_key_file
      ];
      key_step = process.step key_step_name key_invocation { };
      directory_invocation =
        process.invocation "${directory_program}/bin/secret_directory"
          [
            (home_path directory)
          ];
      directory_step = process.step directory_step_name directory_invocation { };
      secret_presence = node.names != [ ];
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
          predecessors = [
            key_step_name
            directory_step_name
          ];
        };
    in
    {
      interface = { inherit directory; };
      contributions = [
        (contribution ports.preferences {
          activation.steps = [
            key_step
          ]
          ++ optional secret_presence directory_step
          ++ map decryption_step node.names;
          persistence.directories = persistent_directories;
        })
      ];
    };
}

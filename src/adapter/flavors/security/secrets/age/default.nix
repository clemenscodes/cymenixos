{ cymenixos, ... }:
let
  secret_decryption =
    cymenixos.tree.families."flavors/security/secrets/decryption";
  secret_publication =
    cymenixos.tree.families."flavors/security/secrets/publication";
  secret_publication_probe =
    cymenixos.tree.families."flavors/security/secrets/publication_probe";
  inherit (cymenixos.linux) account_homes;
  inherit (cymenixos.linux.structures) channels;
  inherit (builtins)
    all
    any
    attrNames
    attrValues
    concatMap
    elem
    filter
    head
    length
    match
    readFile
    split
    stringLength
    substring
    ;
  inherit (cymenixos.packages)
    age
    coreutils
    keyutils
    lib
    util-linux
    writeShellApplication
    ;
  inherit (lib)
    hasPrefix
    optional
    optionals
    unique
    ;
  inherit (cymenixos)
    adapter
    error
    ports
    process
    structure
    type
    ;
  inherit (ports.flavors.security) tokens;
  inherit (cymenixos.linux.paths) secrets;
  secrets_directory = secrets.directory;
  account_directory = account: "${secrets.account_directory}/${account}";

  content_patterns = [
    "age-encryption.org/v1\n.*"
    "-----BEGIN AGE ENCRYPTED FILE-----\n.*"
  ];
  pattern_presence = content: pattern: match pattern content != null;
  claim_presence =
    source: any (pattern_presence (readFile "${source}")) content_patterns;
  publication = {
    directory = secrets_directory;
    account_directory = "${secrets_directory}/${secrets.account_directory}";
    claim = claim_presence;
    decryption = "${card_decryption}/bin/card_decryption";
  };
  command = cymenixos.linux.command_assembly { };
  identity_decryption =
    identity_file:
    writeShellApplication {
      name = "identity_decryption";
      runtimeInputs = [ command ];
      text = ''
        exec cymenixos card decryption --identity ${identity_file} "$1"
      '';
    };
  card_decryption = writeShellApplication {
    name = "card_decryption";
    runtimeInputs = [ command ];
    text = ''
      exec cymenixos card decryption "$1"
    '';
  };
  opening_program = writeShellApplication {
    name = "secret_opening";
    runtimeInputs = [
      age
      coreutils
      secret_publication.program
      command
      keyutils
      util-linux
    ];
    runtimeEnv.SECRET_OWNER = "age";
    text = readFile ./opening.sh;
  };
  provisioning_program = writeShellApplication {
    name = "provision_secret";
    runtimeInputs = [
      coreutils
      command
    ];
    text = readFile ./provisioning.sh;
  };
  replacement = structure "age replacement" {
    identity_file = structure.field type.text { };
    directory = structure.field type.text { };
  };
  decryption = structure "age decryption" {
    hardware_tokens = structure.field type.boolean { default = false; };
    identity_file = structure.field (type.option type.text) { default = null; };
  };
  segment_pattern = "[[:print:]]+";
  segment_validity =
    segment:
    match segment_pattern segment != null && segment != "." && segment != "..";
  path_segments = text: filter (part: part != [ ]) (split "/" text);
  name_validity = name: name != "" && all segment_validity (path_segments name);
  prefix = "${secrets_directory}/";
  relative_path = path: substring (stringLength prefix) (stringLength path) path;
  path_validity =
    path:
    substring 0 (stringLength prefix) path == prefix
    && name_validity (relative_path path);
  received_offers =
    preferences: account:
    let
      homes = preferences.${account};
      home_offers = home: home.secrets or [ ];
      account_offer = stated: stated // { owner = account; };
    in
    map account_offer (concatMap home_offers homes);
  published_secret =
    stated:
    let
      account_presence = stated.owner != null;
      relative_name =
        if account_presence then
          "${account_directory stated.owner}/${stated.name}"
        else
          stated.name;
    in
    {
      inherit (stated)
        name
        source
        owner
        mode
        ;
      key = relative_name;
      path = "${secrets_directory}/${relative_name}";
    }
    // (
      if account_presence then
        { private_directory = account_directory stated.owner; }
      else
        { }
    );
  duplicates =
    texts:
    unique (
      filter (text: length (filter (candidate: candidate == text) texts) > 1) texts
    );
in
adapter {
  port = ports.flavors.security.secrets;
  name = "age";
  dependencies = {
    tokens.hardware_token = type.map (type.adapter tokens.hardware_token);
    realizations = {
      home = type.realizations "home" channels.home;
      secrets = type.realizations "secrets" channels.secrets;
      sealed_keys = type.realizations "sealed_keys" channels.sealed_keys;
    };
  };
  kernel_interfaces = [ "linux" ];
  realizations = [
    "probes"
    "root"
  ];
  required_realizations = [ "root" ];
  settings = structure "age" {
    decryption = structure.field decryption { default = { }; };
    replacement = structure.field (type.option replacement) { default = null; };
  };
  implementation =
    {

      settings,
      dependencies ? { },
      ...
    }:
    let
      inherit (settings) replacement;
      replacement_presence = replacement != null;
      replacement_decryption = {
        hardware_tokens = false;
        inherit (replacement) identity_file;
      };
      decryption =
        if replacement_presence then replacement_decryption else settings.decryption;
      preferences = account_homes (dependencies.realizations.home or [ ]);
      hardware_tokens = dependencies.tokens.hardware_token or { };
      token_programs = filter (program: program != null) (
        map (token: token.decryption_program) (attrValues hardware_tokens)
      );
      stated_token_programs =
        if decryption.hardware_tokens then token_programs else [ ];
      decryption_program = secret_decryption.program {
        token_programs = stated_token_programs;
        inherit (decryption) identity_file;
      };
      sealed_keys = dependencies.realizations.sealed_keys or [ ];
      keyring_prefix =
        if replacement_presence || sealed_keys == [ ] then
          ""
        else
          (head sealed_keys).value.keyring_prefix;
      decryption_environment.DECRYPTION_PROGRAM = "${decryption_program}/bin/secret_decryption";
      opening_environment = decryption_environment // {
        KEYRING_PREFIX = keyring_prefix;
      };
      secret_offers = dependencies.realizations.secrets or [ ];
      offer_secrets = offer: offer.value.secrets;
      machine_offers = concatMap offer_secrets secret_offers;
      account_offers = concatMap (received_offers preferences) (
        attrNames preferences
      );
      test_value_presence = source: hasPrefix "${replacement.directory}/" "${source}";
      replacement_claim = source: test_value_presence source || claim_presence source;
      stated_publication =
        if replacement_presence then replaced_publication else publication;
      claimed_presence = stated: stated_publication.claim stated.source;
      claimed_offers = filter claimed_presence (machine_offers ++ account_offers);
      provision_presence = stated: stated.provision_path != null;
      publication_presence = stated: !(provision_presence stated);
      replacement_source =
        key: source:
        if replacement_presence then "${replacement.directory}/${key}.age" else source;
      replaced_secret =
        secret: secret // { source = replacement_source secret.key secret.source; };
      replaced_provision =
        stated: stated // { source = replacement_source stated.name stated.source; };
      provisions = map replaced_provision (filter provision_presence claimed_offers);
      published_secrets = map published_secret (
        filter publication_presence claimed_offers
      );
      every_secret = unique (map replaced_secret published_secrets);
      private_directories = unique (
        concatMap (
          secret: if secret ? private_directory then [ secret.private_directory ] else [ ]
        ) every_secret
      );
      secret_arguments = secret: [
        "--secret"
        secret.source
        (relative_path secret.path)
        secret.mode
      ];
      private_arguments = stated_directory: [
        "--private"
        stated_directory
      ];
      publication_invocation =
        process.invocation "${opening_program}/bin/secret_opening" (
          concatMap secret_arguments every_secret
          ++ concatMap private_arguments private_directories
        )
        // {
          environment = opening_environment;
        };
      account_secrets = filter (secret: secret.owner != null) every_secret;
      accounts = unique (map (secret: secret.owner) account_secrets);
      ownership_paths =
        account:
        map (secret: secret.path) (
          filter (secret: secret.owner == account) account_secrets
        )
        ++ map (stated_directory: "${secrets_directory}/${stated_directory}") (
          filter (
            stated_directory: stated_directory == account_directory account
          ) private_directories
        );
      secret_ownership_invocation =
        account:
        process.invocation "${coreutils}/bin/chown" (
          [ account ] ++ ownership_paths account
        );
      provisioning_invocation =
        stated:
        process.invocation "${provisioning_program}/bin/provision_secret" [
          stated.source
          stated.provision_path
          stated.mode
        ]
        // {
          environment = decryption_environment;
        };
      account_provision = stated: stated.owner != null;
      ownership_invocation =
        stated:
        process.invocation "${coreutils}/bin/chown" [
          stated.owner
          stated.provision_path
        ];
      ownership_invocations = map ownership_invocation (
        filter account_provision provisions
      );
      invalid_secrets = filter (secret: !(path_validity secret.path)) every_secret;
      name_error =
        secret:
        error.mismatch.type {
          path = [ "secrets" ];
          expectation = "a secret whose name has printable segments, never . or ..";
          finding = secret.name;
        };
      duplicate_error =
        path:
        error.mismatch.type {
          path = [ "secrets" ];
          expectation = "every secret at a path of its own";
          finding = "two secrets at ${path}";
        };
      secret_paths = map (secret: secret.path) every_secret;
      private_paths = map (
        stated_directory: "${secrets_directory}/${stated_directory}"
      ) private_directories;
      enclosing_paths = filter (
        path:
        any (candidate: hasPrefix "${path}/" candidate) (secret_paths ++ private_paths)
      ) secret_paths;
      private_collisions = filter (path: elem path private_paths) secret_paths;
      nesting_error =
        path:
        error.mismatch.type {
          path = [ "secrets" ];
          expectation = "a secret with no other secret or directory of an account below it";
          finding = path;
        };
      token_error = error.mismatch.type {
        path = [
          "decryption"
          "hardware_tokens"
        ];
        expectation = "a token of tokens.hardware_token with a program of decryption";
        finding = "none in tokens.hardware_token";
      };
      identity_error = error.mismatch.type {
        path = [ "decryption" ];
        expectation = "hardware tokens or a file of identities";
        finding = "neither";
      };
      work_presence = every_secret != [ ] || provisions != [ ];
      publication_probe = secret_publication_probe.probe {
        owner = "age";
        published_paths = map (secret: secret.path) every_secret;
        inherit private_directories;
      };
      stated_decryption_errors =
        optional (decryption.hardware_tokens && token_programs == [ ]) token_error
        ++ optional (
          !decryption.hardware_tokens && decryption.identity_file == null
        ) identity_error;
      errors =
        map name_error invalid_secrets
        ++ map duplicate_error (duplicates secret_paths)
        ++ map nesting_error (unique (enclosing_paths ++ private_collisions))
        ++ optionals work_presence stated_decryption_errors;
      replaced_publication = publication // {
        claim = replacement_claim;
        decryption = "${identity_decryption replacement.identity_file}/bin/identity_decryption";
      };
      outcome = {
        interface = stated_publication // {
          realization = {
            probes = optional work_presence { probes = [ publication_probe ]; };
            root = optional work_presence {
              programs = [ age ];
              phases = {
                preparation = [ publication_invocation ];
                transition = map secret_ownership_invocation accounts ++ ownership_invocations;
                provisioning = map provisioning_invocation provisions;
              };
            };
          };
        };
      };
    in
    {
      inherit errors;
      interface = stated_publication // {
        realization = if errors == [ ] then outcome.interface.realization else { };
      };
    };
}

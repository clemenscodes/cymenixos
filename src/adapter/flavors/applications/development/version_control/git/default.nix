{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    packages
    ports
    selection
    structure
    type
    ;
  inherit (builtins)
    attrValues
    concatMap
    concatStringsSep
    foldl'
    listToAttrs
    readFile
    replaceStrings
    ;
  inherit (packages)
    lib
    poppler-utils
    writeShellApplication
    writeText
    ;
  inherit (lib)
    escapeShellArgs
    filterAttrs
    getExe
    mapNullable
    optional
    optionalAttrs
    recursiveUpdate
    ;
  inherit (lib.generators) toGitINI;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications) keys mail text;
  inherit (ports.flavors.security) keyring;
  inherit (structure) list_field option_field;
  git_packages = structure "git packages" {
    version_control = field type.derivation { default = packages.gitFull; };
    branching = field type.derivation { default = packages.gitflow; };
  };
  argument_text = argument: argument.text;
  invocation_text =
    invocation:
    let
      argument_texts = map argument_text invocation.arguments;
    in
    concatStringsSep " " [
      invocation.program
      (escapeShellArgs argument_texts)
    ];
  forge_credentials = forge: forge.credentials;
  keyring_helpers.secret_service = "libsecret";
  keyring_helper =
    stated_keyring:
    if stated_keyring == null then
      null
    else
      keyring_helpers.${stated_keyring.protocol} or null;
  credential_helper =
    store: stated_keyring:
    if store == "none" then
      null
    else if store != null then
      store
    else
      keyring_helper stated_keyring;
  comparison_tool = "editor";
  editor_comparison = interface: interface.comparison;
  file_variables = {
    original = "$LOCAL";
    revision = "$REMOTE";
    current_version = "$LOCAL";
    incoming_version = "$REMOTE";
    base = "$BASE";
    result = "$MERGED";
  };
  file_argument = file: "\"${file_variables.${file}}\"";
  comparison_command =
    comparison_part:
    let
      file_arguments = map file_argument comparison_part.files;
      command_text = invocation_text comparison_part.invocation;
    in
    concatStringsSep " " ([ command_text ] ++ file_arguments);
  tool_entries = {
    tool = comparison_tool;
    guitool = comparison_tool;
  };
  difference_sections = difference: {
    diff = tool_entries;
    difftool.${comparison_tool}.cmd = comparison_command difference;
  };
  merge_sections = merge: {
    merge = tool_entries;
    mergetool.${comparison_tool}.cmd = comparison_command merge;
  };
  credential_section = credential: {
    name = credential.address;
    value.helper = [
      ""
      (invocation_text credential.invocation)
    ];
  };
  identity_section = submission_program: account: {
    name = account.address;
    value = {
      envelopeSender = "auto";
      from = "${account.display_name} <${account.address}>";
      sendmailCmd = submission_program;
    };
  };
  value_presence = _: value: value != null;
  present_entries = filterAttrs value_presence;
  section_presence = _: section: section != { };
  present_sections = filterAttrs section_presence;
  pulling_entries = {
    merge.rebase = false;
    rebase.rebase = true;
    fast_forward.ff = "only";
  };
  push_targets = {
    current = "current";
    upstream = "upstream";
    simple = "simple";
    matching = "matching";
    nothing = "nothing";
  };
  upstream_setups = {
    automatic = true;
    manual = false;
  };
  line_ending_conversions = {
    input = "input";
    input_and_output = true;
    none = false;
  };
  whitespace_error = replaceStrings [ "_" ] [ "-" ];
  whitespace_text =
    errors:
    if errors == [ ] then
      null
    else
      concatStringsSep "," (map whitespace_error errors);
  enumerated_value = values: name: if name == null then null else values.${name};
  signing_section = subject: {
    name = subject;
    value.gpgSign = true;
  };
  pdf_text = writeShellApplication {
    name = "pdf-text";
    runtimeInputs = [ poppler-utils ];
    text = readFile ./pdf_text.sh;
  };
  conversion_drivers.pdf = {
    pattern = "*.pdf";
    program = getExe pdf_text;
  };
  conversion_line =
    conversion: "${conversion_drivers.${conversion}.pattern} diff=${conversion}";
  conversion_section = conversion: {
    name = conversion;
    value.textconv = conversion_drivers.${conversion}.program;
  };
  conversions = structure "git conversions" {
    documents = list_field (type.enumeration [ "pdf" ]);
  };
  comparison = structure "git comparison" {
    prompt = option_field type.boolean;
    backup = option_field type.boolean;
    conversions = field conversions { default = { }; };
  };
in
adapter {
  port = ports.flavors.applications.development.version_control;
  name = "git";
  receivers = [ preferences ];
  dependencies = {
    key_agent = type.option (type.adapter keys.agent);
    accounts = type.option (type.collection mail.accounts);
    synchronizers = type.map (type.adapter mail.synchronization);
    editors = type.map (type.adapter text.editors);
    keyring = type.option (type.adapter keyring);
  };
  settings = structure "git" {
    packages = field git_packages { default = { }; };
    comparison = field comparison { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (node)
        author
        signature
        branches
        pulling
        pushing
        text
        ;
      inherit (dependencies)
        key_agent
        accounts
        synchronizers
        editors
        forges
        ;
      inherit (settings.packages) version_control branching;
      signing_presence = signature != null && key_agent != null;
      author_entries = optionalAttrs (author != null) {
        inherit (author) name;
        email = author.mail_address;
      };
      signing_key_entries = optionalAttrs signing_presence {
        signingKey = signature.key;
      };
      user_entries = author_entries // signing_key_entries;
      user_sections = optionalAttrs (user_entries != { }) {
        user = user_entries;
      };
      subject_sections = listToAttrs (map signing_section signature.subjects);
      signing_sections = optionalAttrs signing_presence (
        subject_sections
        // {
          gpg = {
            format = "openpgp";
            openpgp.program = key_agent.programs.signature;
          };
        }
      );
      credential_store = credential_helper node.credentials.store dependencies.keyring;
      credentials = concatMap forge_credentials (attrValues forges);
      address_sections = listToAttrs (map credential_section credentials);
      store_entries = optionalAttrs (credential_store != null) {
        helper = credential_store;
      };
      credential_entries = store_entries // address_sections;
      credential_sections = optionalAttrs (credential_entries != { }) {
        credential = credential_entries;
      };
      synchronizer = selection.default_interface synchronizers;
      mail_presence = accounts != null && synchronizer != null;
      mail_accounts = attrValues accounts.entries;
      mail_identity = identity_section synchronizer.submission_program;
      identity_sections = map mail_identity mail_accounts;
      mail_sections = optionalAttrs mail_presence {
        sendemail = listToAttrs identity_sections;
      };
      default_editor = selection.default_interface editors;
      comparison = mapNullable editor_comparison default_editor;
      difference = if comparison == null then null else comparison.difference;
      merge = if comparison == null then null else comparison.merge;
      difference_entries = optionalAttrs (difference != null) (
        difference_sections difference
      );
      merge_entries = optionalAttrs (merge != null) (merge_sections merge);
      prompt_entries = present_entries { prompt = settings.comparison.prompt; };
      backup_entries = present_entries {
        keepBackup = settings.comparison.backup;
      };
      core_entries = present_entries {
        whitespace = whitespace_text text.whitespace.errors;
        autocrlf = enumerated_value line_ending_conversions text.line_ending.conversion;
      };
      push_entries = present_entries {
        default = enumerated_value push_targets pushing.target;
        autoSetupRemote = enumerated_value upstream_setups pushing.upstream;
      };
      pull_entries =
        if pulling.strategy == null then { } else pulling_entries.${pulling.strategy};
      init_entries = present_entries { defaultBranch = branches.default; };
      documents = settings.comparison.conversions.documents;
      conversion_entries = listToAttrs (map conversion_section documents);
      behaviour_sections = present_sections {
        core = core_entries;
        init = init_entries;
        pull = pull_entries;
        push = push_entries;
        difftool = prompt_entries;
        mergetool = prompt_entries // backup_entries;
        diff = conversion_entries;
      };
      sections = foldl' recursiveUpdate behaviour_sections [
        credential_sections
        user_sections
        signing_sections
        mail_sections
        difference_entries
        merge_entries
      ];
      configuration = writeText "config" (toGitINI sections);
      configuration_entry = {
        path = ".config/git/config";
        source = "${configuration}";
      };
      attributes = writeText "attributes" (
        concatStringsSep "\n" (map conversion_line documents) + "\n"
      );
      attributes_entries = optional (documents != [ ]) {
        path = ".config/git/attributes";
        source = "${attributes}";
      };
    in
    {
      contributions = [
        (contribution preferences {
          programs = [
            version_control
            branching
          ];
          files = [ configuration_entry ] ++ attributes_entries;
        })
      ];
    };
}

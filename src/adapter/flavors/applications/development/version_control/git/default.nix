{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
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
    head
    listToAttrs
    readFile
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
  inherit (ports.flavors.applications) keys mail text;
  inherit (cymenixos.linux.structures) channels;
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
  agent_programs = agent: agent.programs;
  keyring_helpers.secret_service = "libsecret";
  keyring_helper =
    keyring_offers:
    if keyring_offers == [ ] then
      null
    else
      keyring_helpers.${(head keyring_offers).value.protocol} or null;
  credential_helper =
    store: keyring_offers:
    if store != null && !store then null else keyring_helper keyring_offers;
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
    current_branch = "current";
    upstream_branch = "upstream";
    namesake_upstream_branch = "simple";
    matching_branches = "matching";
  };
  line_ending_conversions = {
    recording = "input";
    recording_and_checkout = true;
  };
  whitespace_errors = {
    trailing_whitespace = "trailing-space";
    space_before_tab = "space-before-tab";
    space_indentation = "indent-with-non-tab";
    tab_indentation = "tab-in-indent";
    line_end_whitespace = "blank-at-eol";
    file_end_blank_lines = "blank-at-eof";
    carriage_return_terminator = "cr-at-eol";
  };
  whitespace_error = name: whitespace_errors.${name};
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
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  dependencies = {
    key_agents = type.map (type.adapter keys.agent);
    accounts = type.option (type.collection mail.accounts);
    submitters = type.map (type.adapter mail.submission);
    editors = type.map (type.adapter text.editors);
    realizations.keyring = type.realizations "keyring" channels.keyring;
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
        key_agents
        accounts
        submitters
        editors
        forges
        ;
      inherit (settings.packages) version_control branching;
      key_programs = mapNullable agent_programs (
        selection.default_interface key_agents
      );
      signing_presence = signature != null && key_programs != null;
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
            openpgp.program = key_programs.signature;
          };
        }
      );
      credential_store = credential_helper node.credentials.store dependencies.realizations.keyring;
      credentials = concatMap forge_credentials (attrValues forges);
      address_sections = listToAttrs (map credential_section credentials);
      store_entries = optionalAttrs (credential_store != null) {
        helper = credential_store;
      };
      credential_entries = store_entries // address_sections;
      credential_sections = optionalAttrs (credential_entries != { }) {
        credential = credential_entries;
      };
      submitter = selection.default_interface submitters;
      mail_presence = accounts != null && submitter != null;
      mail_accounts = attrValues accounts.entries;
      mail_identity = identity_section submitter.program;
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
        default =
          if pushing.target == null then "nothing" else push_targets.${pushing.target};
        autoSetupRemote = pushing.upstream_automation;
      };
      pull_entries =
        if pulling.strategy == null then { } else pulling_entries.${pulling.strategy};
      init_entries = present_entries { defaultBranch = branches.default_name; };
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
      interface.realization = {
        home = [
          {
            programs = [
              version_control
              branching
            ];
            files = [ configuration_entry ] ++ attributes_entries;
          }
        ];
      };
    };
}

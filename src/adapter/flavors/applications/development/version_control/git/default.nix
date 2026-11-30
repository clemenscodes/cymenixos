{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    attrValues
    concatMap
    concatStringsSep
    foldl'
    listToAttrs
    ;
  inherit (packages) lib writeText;
  inherit (lib)
    escapeShellArgs
    mapNullable
    optionalAttrs
    recursiveUpdate
    ;
  inherit (lib.generators) toGitINI;
  inherit (core.module_system) collection;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications) keys mail text;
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
  prompt_sections = {
    prompt = false;
    guiDefault = false;
  };
  base_sections = {
    core = {
      whitespace = "trailing-space,space-before-tab";
      autocrlf = "input";
    };
    init.defaultBranch = "main";
    pull.rebase = false;
    push = {
      autoSetupRemote = true;
      default = "current";
    };
    difftool = prompt_sections;
    mergetool = prompt_sections // {
      keepBackup = false;
    };
  };
  attributes_entry = {
    path = ".config/git/attributes";
    source = "${./foreign_code/attributes}";
  };
in
adapter {
  port = ports.flavors.applications.development.version_control;
  name = "git";
  receivers = [ preferences ];
  dependencies = {
    key_agent = type.option (type.adapter keys.agent);
    accounts = type.option (type.collection mail.accounts);
    synchronization = type.option (type.adapter mail.synchronization);
    editors = type.option (type.collection text.editors);
  };
  settings = structure "git" {
    packages = field git_packages { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (node) author signature;
      inherit (dependencies)
        key_agent
        accounts
        synchronization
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
      signing_sections = optionalAttrs signing_presence {
        commit.gpgSign = true;
        tag.gpgSign = true;
        gpg = {
          format = "openpgp";
          openpgp.program = key_agent.signing_program;
        };
      };
      credentials = concatMap forge_credentials (attrValues forges);
      address_sections = listToAttrs (map credential_section credentials);
      credential_sections.credential = {
        helper = "libsecret";
      }
      // address_sections;
      mail_presence = accounts != null && synchronization != null;
      mail_accounts = attrValues accounts.entries;
      mail_identity = identity_section synchronization.submission_program;
      identity_sections = map mail_identity mail_accounts;
      mail_sections = optionalAttrs mail_presence {
        sendemail = listToAttrs identity_sections;
      };
      default_editor = collection.default_interface editors "default_editor";
      comparison = mapNullable editor_comparison default_editor;
      difference = if comparison == null then null else comparison.difference;
      merge = if comparison == null then null else comparison.merge;
      difference_entries = optionalAttrs (difference != null) (
        difference_sections difference
      );
      merge_entries = optionalAttrs (merge != null) (merge_sections merge);
      sections = foldl' recursiveUpdate base_sections [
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
    in
    {
      contributions = [
        (contribution preferences {
          programs = [
            version_control
            branching
          ];
          files = [
            configuration_entry
            attributes_entry
          ];
        })
      ];
    };
}

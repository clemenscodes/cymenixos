{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling packages type;
  inherit (builtins)
    concatStringsSep
    foldl'
    listToAttrs
    readFile
    ;
  inherit (packages) lib writeShellApplication writeText;
  inherit (lib)
    escapeShellArgs
    getExe
    recursiveUpdate
    ;
  inherit (lib.generators) toGitINI;
  inherit (fixture) instance program_names entry_paths;
  key = "development.version_control.adapters.git";
  port_node =
    cymenixos.tree.nodes."flavors/applications/development/version_control";
  adapter = port_node.adapters.git;
  configuration_path = ".config/git/config";
  author = {
    name = "Alice";
    mail_address = "alice@example.com";
  };
  signature = {
    key = "ABCD1234";
    subjects = [
      "commit"
      "tag"
    ];
  };
  version_control_applications = version_control: {
    development = { inherit version_control; };
  };
  git_instance =
    {
      applications,
      alice ? { },
      user ? "alice",
    }:
    instance {
      inherit
        applications
        alice
        user
        key
        ;
    };
  plain_instance = git_instance {
    applications = version_control_applications { adapter = [ "git" ]; };
  };
  configuration_source =
    assembly: fixture.file_source configuration_path assembly.realization.home;
  default_sections.push.default = "simple";
  sections_source =
    sections:
    let
      configuration_sections = foldl' recursiveUpdate default_sections sections;
      configuration_text = toGitINI configuration_sections;
    in
    "${writeText "config" configuration_text}";
  author_sections.user = {
    email = "alice@example.com";
    name = "Alice";
  };
  forge_applications = version_control_applications {
    adapter = [ "git" ];
    forges.adapter = [ "gh" ];
  };
  forge_interface =
    (instance {
      applications = forge_applications;
      key = "development.version_control.forges.adapters.gh";
    }).interface;
  argument_text = argument: argument.text;
  credential_section = credential: {
    name = credential.address;
    value.helper = [
      ""
      (concatStringsSep " " (
        [ credential.invocation.program ]
        ++ map argument_text credential.invocation.arguments
      ))
    ];
  };
  forge_sections.credential = listToAttrs (
    map credential_section forge_interface.credentials
  );
  agent_applications = {
    development.version_control.adapter = [ "git" ];
    keys.agent.adapter = [ "gnupg" ];
  };
  agent_interface =
    (instance {
      applications = agent_applications;
      key = "keys.agent.adapters.gnupg";
    }).interface;
  key_sections = {
    user.signingKey = "ABCD1234";
    gpg = {
      format = "openpgp";
      openpgp.program = agent_interface.programs.signature;
    };
  };
  signing_sections = key_sections // {
    commit.gpgSign = true;
    tag.gpgSign = true;
  };
  behaviour = {
    branches.default_name = "main";
    pulling.strategy = "merge";
    pushing = {
      target = "current_branch";
      upstream_automation = true;
    };
    text = {
      whitespace.errors = [
        "trailing_whitespace"
        "space_before_tab"
      ];
      line_ending.conversion = "recording";
    };
    credentials.store = true;
  };
  behaviour_sections = {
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
  };
  strategy_source = strategy: stated_source { pulling = { inherit strategy; }; };
  adapter_source =
    settings:
    applications_source {
      development.version_control = {
        adapter = [ "git" ];
        adapters.git = settings;
      };
    };
  comparison_settings.comparison = {
    prompt = false;
    backup = false;
  };
  comparison_behaviour_sections = {
    difftool.prompt = false;
    mergetool = {
      prompt = false;
      keepBackup = false;
    };
  };
  document_instance = git_instance {
    applications.development.version_control = {
      adapter = [ "git" ];
      adapters.git.comparison.conversions.documents = [ "pdf" ];
    };
  };
  document_homes = document_instance.realization.home;
  attributes_source = fixture.file_source ".config/git/attributes" document_homes;
  pdf_text = writeShellApplication {
    name = "pdf-text";
    runtimeInputs = [ packages.poppler-utils ];
    text = readFile ../pdf_text.sh;
  };
  document_sections.diff.pdf.textconv = getExe pdf_text;
  mail_sections.sendemail."alice@example.com" = {
    envelopeSender = "auto";
    from = "Alice <alice@example.com>";
    sendmailCmd = submitter_interface.program;
  };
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
      inherit (comparison_part) invocation;
      argument_text = argument: argument.text;
      argument_texts = map argument_text invocation.arguments;
      file_arguments = map file_argument comparison_part.files;
      command_parts = [
        invocation.program
        (escapeShellArgs argument_texts)
      ];
    in
    concatStringsSep " " (command_parts ++ file_arguments);
  tool_entries = {
    tool = "editor";
    guitool = "editor";
  };
  comparison_sections = comparison: {
    diff = tool_entries;
    difftool.editor.cmd = comparison_command comparison.difference;
    merge = tool_entries;
    mergetool.editor.cmd = comparison_command comparison.merge;
  };
  applications_source =
    applications:
    configuration_source (git_instance {
      inherit applications;
    });
  stated_source =
    version_control:
    applications_source (
      version_control_applications ({ adapter = [ "git" ]; } // version_control)
    );
  agent_source =
    version_control:
    applications_source {
      development.version_control = {
        adapter = [ "git" ];
      }
      // version_control;
      keys.agent.adapter = [ "gnupg" ];
    };
  editor_applications = editors: {
    development.version_control.adapter = [ "git" ];
    text = { inherit editors; };
  };
  editor_source = editors: applications_source (editor_applications editors);
  default_editors = editor_adapter: {
    adapter = [ editor_adapter ];
    default_editor = editor_adapter;
  };
  default_editor_source =
    editor_adapter: editor_source (default_editors editor_adapter);
  editor_comparison =
    editor_adapter:
    let
      editor_instance = instance {
        applications = editor_applications (default_editors editor_adapter);
        key = "text.editors.adapters.${editor_adapter}";
      };
    in
    editor_instance.interface.comparison;
  editor_adapters = [
    "neovim"
    "vscode"
  ];
  keyring_source =
    version_control:
    configuration_source (instance {
      applications = version_control_applications (
        { adapter = [ "git" ]; } // version_control
      );
      flavor.security.keyring.adapter = "gnome_keyring";
      inherit key;
    });
  keyring_sections.credential.helper = "libsecret";
  editor_comparison_source =
    editor_adapter:
    sections_source [ (comparison_sections (editor_comparison editor_adapter)) ];
  mail_account = {
    address = "alice@example.com";
    display_name = "Alice";
    login = {
      name = "alice";
      password = fixture.secret;
    };
    servers = {
      submission.host = "smtp.example.com";
      retrieval.host = "imap.example.com";
    };
  };
  mail_applications = {
    development.version_control.adapter = [ "git" ];
    mail = {
      accounts = {
        default_account = "work";
        work = mail_account;
      };
      submission.adapter = [ "msmtp" ];
    };
  };
  mail_source = applications_source mail_applications;
  submitter_interface =
    (instance {
      applications = mail_applications;
      key = "mail.submission.adapters.msmtp";
    }).interface;
  synchronized_applications = mail_applications // {
    mail = removeAttrs mail_applications.mail [ "submission" ] // {
      synchronization.adapter = [ "isync" ];
    };
  };
  alice_preference.applications.development.version_control = {
    inherit author;
  };
  preference_source =
    user:
    configuration_source (git_instance {
      applications = version_control_applications { adapter = [ "git" ]; };
      alice = alice_preference;
      inherit user;
    });
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  filled_settings = filling {
    type = adapter.settings;
    value = { };
  };
in
[
  {
    name = "a flavor with git and no author assembles without an error";
    outcome = plain_instance.errors;
    expectation = [ ];
  }
  {
    name = "git and git-flow are programs of the account";
    outcome = program_names plain_instance.realization.home;
    expectation = [
      "git-with-svn"
      "gitflow"
    ];
  }
  {
    name = "git writes its configuration alone in the home by default";
    outcome = entry_paths "files" plain_instance.realization.home;
    expectation = [ ".config/git/config" ];
  }
  {
    name = "a flavor without settings leaves every behaviour to git";
    outcome = configuration_source plain_instance;
    expectation = sections_source [ ];
  }
  {
    name = "the branch, pulling, pushing, text and credentials reach git";
    outcome = stated_source behaviour;
    expectation = sections_source [ behaviour_sections ];
  }
  {
    name = "every strategy of pulling has its entries in git";
    outcome = map strategy_source [
      "rebase"
      "fast_forward"
    ];
    expectation = [
      (sections_source [ { pull.rebase = true; } ])
      (sections_source [ { pull.ff = "only"; } ])
    ];
  }
  {
    name = "a target of pushing of null pushes nothing without a name";
    outcome = stated_source { pushing.target = null; };
    expectation = sections_source [ { push.default = "nothing"; } ];
  }
  {
    name = "the prompt and the backup of the comparison reach git";
    outcome = adapter_source comparison_settings;
    expectation = sections_source [ comparison_behaviour_sections ];
  }
  {
    name = "a conversion of documents adds its attributes and its driver";
    outcome = {
      files = entry_paths "files" document_instance.realization.home;
      attributes = attributes_source;
      configuration = configuration_source document_instance;
    };
    expectation = {
      files = [
        ".config/git/config"
        ".config/git/attributes"
      ];
      attributes = "${writeText "attributes" "*.pdf diff=pdf\n"}";
      configuration = sections_source [ document_sections ];
    };
  }
  {
    name = "a signature without subjects names its key and signs nothing";
    outcome = agent_source { signature.key = "ABCD1234"; };
    expectation = sections_source [ key_sections ];
  }
  {
    name = "the author is the user of git";
    outcome = stated_source { inherit author; };
    expectation = sections_source [ author_sections ];
  }
  {
    name = "the author alice prefers reaches alice and never bob";
    outcome = {
      alice = preference_source "alice";
      bob = preference_source "bob";
    };
    expectation = {
      alice = sections_source [ author_sections ];
      bob = sections_source [ ];
    };
  }
  {
    name = "a signature without an agent of keys signs nothing";
    outcome = stated_source { inherit signature; };
    expectation = sections_source [ ];
  }
  {
    name = "a signature with an agent of keys signs its subjects with its key";
    outcome = agent_source { inherit signature; };
    expectation = sections_source [ signing_sections ];
  }
  {
    name = "a signature with an agent of keys that offers no program signs nothing";
    outcome = applications_source {
      development.version_control = {
        adapter = [ "git" ];
        inherit signature;
      };
      keys.agent.adapter = [ "openssh" ];
    };
    expectation = sections_source [ ];
  }
  {
    name = "a signature signs through the program of the default agent of keys";
    outcome = applications_source {
      development.version_control = {
        adapter = [ "git" ];
        inherit signature;
      };
      keys.agent = {
        adapter = [
          "gnupg"
          "openssh"
        ];
        default_agent = "gnupg";
      };
    };
    expectation = sections_source [ signing_sections ];
  }
  {
    name = "a forge adds its credentials to the configuration of git";
    outcome = stated_source { forges.adapter = [ "gh" ]; };
    expectation = sections_source [ forge_sections ];
  }
  {
    name = "the accounts of mail add their identities to git";
    outcome = mail_source;
    expectation = sections_source [ mail_sections ];
  }
  {
    name = "git sends no mail through a synchronizer without a submitter";
    outcome = applications_source synchronized_applications;
    expectation = sections_source [ ];
  }
  {
    name = "the comparison of the default editor compares and merges for git";
    outcome = default_editor_source "neovim";
    expectation = editor_comparison_source "neovim";
  }
  {
    name = "the comparison follows the default editor";
    outcome = map default_editor_source editor_adapters;
    expectation = map editor_comparison_source editor_adapters;
  }
  {
    name = "editors without a default editor add no tool of comparison to git";
    outcome = editor_source {
      adapter = [
        "neovim"
        "vscode"
      ];
    };
    expectation = sections_source [ ];
  }
  {
    name = "git uses the packages of git and of git-flow by default";
    outcome = {
      version_control = filled_settings.packages.version_control.pname;
      branching = filled_settings.packages.branching.pname;
    };
    expectation = {
      version_control = "git-with-svn";
      branching = "gitflow";
    };
  }
  {
    name = "a package of git is a derivation, never a text";
    outcome = settings_errors { packages.version_control = "git"; };
    expectation = [ "type_mismatch" ];
  }
  {
    name = "the tool of differences is no setting of git";
    outcome = settings_errors { difference_tool = "nvimdiff"; };
    expectation = [ "field_excess" ];
  }
  {
    name = "the keyring of the flavor retains the credentials of git through libsecret";
    outcome = keyring_source { };
    expectation = sections_source [ keyring_sections ];
  }
  {
    name = "an absence of the store retains git off the keyring of the flavor";
    outcome = keyring_source { credentials.store = false; };
    expectation = sections_source [ ];
  }
  {
    name = "a presence of the store retains the credentials of git in the keyring of the flavor";
    outcome = keyring_source { credentials.store = true; };
    expectation = sections_source [ keyring_sections ];
  }
  {
    name = "git translates every error of whitespace into the word of git";
    outcome = stated_source {
      text.whitespace.errors = [
        "space_indentation"
        "tab_indentation"
        "line_end_whitespace"
        "file_end_blank_lines"
        "carriage_return_terminator"
      ];
    };
    expectation = sections_source [
      {
        core.whitespace = concatStringsSep "," [
          "indent-with-non-tab"
          "tab-in-indent"
          "blank-at-eol"
          "blank-at-eof"
          "cr-at-eol"
        ];
      }
    ];
  }
  {
    name = "without a keyring and without a store git retains no credentials";
    outcome = stated_source { };
    expectation = sections_source [ ];
  }
]

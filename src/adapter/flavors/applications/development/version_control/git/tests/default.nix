{ cymenixos, platform }:
let
  inherit (cymenixos) filling packages type;
  inherit (builtins) concatStringsSep foldl' match;
  inherit (packages) lib writeText;
  inherit (lib) escapeShellArgs getExe recursiveUpdate;
  inherit (lib.generators) toGitINI;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture) instance program_names entry_paths;
  key = "development.version_control";
  port_node =
    cymenixos.tree.nodes."flavors/applications/development/version_control";
  adapter = port_node.adapters.git;
  configuration_path = ".config/git/config";
  author = {
    name = "Alice";
    mail_address = "alice@example.com";
  };
  signature.key = "ABCD1234";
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
    applications = version_control_applications { adapter = "git"; };
  };
  configuration_source =
    assembly: fixture.file_source configuration_path assembly.contributions;
  prompt_sections = {
    prompt = false;
    guiDefault = false;
  };
  base_sections = {
    core = {
      whitespace = "trailing-space,space-before-tab";
      autocrlf = "input";
    };
    credential.helper = "libsecret";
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
  sections_source =
    sections:
    let
      configuration_sections = foldl' recursiveUpdate base_sections sections;
      configuration_text = toGitINI configuration_sections;
    in
    "${writeText "config" configuration_text}";
  author_sections.user = {
    email = "alice@example.com";
    name = "Alice";
  };
  forge_credential = {
    helper = [
      ""
      "${getExe packages.gh} auth git-credential"
    ];
  };
  forge_sections.credential = {
    "https://github.com" = forge_credential;
    "https://gist.github.com" = forge_credential;
  };
  signing_sections = {
    user.signingKey = "ABCD1234";
    commit.gpgSign = true;
    tag.gpgSign = true;
    gpg = {
      format = "openpgp";
      openpgp.program = "${packages.gnupg}/bin/gpg2";
    };
  };
  mail_sections.sendemail."alice@example.com" = {
    envelopeSender = "auto";
    from = "Alice <alice@example.com>";
    sendmailCmd = "${packages.msmtp}/bin/msmtp";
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
      version_control_applications ({ adapter = "git"; } // version_control)
    );
  agent_source =
    version_control:
    applications_source {
      development.version_control = {
        adapter = "git";
      }
      // version_control;
      keys.agent.adapter = "gnupg";
    };
  editor_applications = editors: {
    development.version_control.adapter = "git";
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
  difference_command =
    editor_adapter:
    let
      inherit (editor_comparison editor_adapter) difference;
    in
    match ".*/bin/([a-z]+)" difference.invocation.program;
  editor_comparison_source =
    editor_adapter:
    sections_source [ (comparison_sections (editor_comparison editor_adapter)) ];
  mail_account = {
    address = "alice@example.com";
    display_name = "Alice";
    login = {
      name = "alice";
      password_file = "/run/secrets/mail";
    };
    servers = {
      submission.host = "smtp.example.com";
      retrieval.host = "imap.example.com";
    };
  };
  mail_source = applications_source {
    development.version_control.adapter = "git";
    mail = {
      accounts = {
        default_account = "work";
        work = mail_account;
      };
      synchronization = {
        default_synchronizer = "isync";
        adapter = [ "isync" ];
      };
    };
  };
  alice_preference.applications.development.version_control = {
    inherit author;
  };
  preference_source =
    user:
    configuration_source (git_instance {
      applications = version_control_applications { adapter = "git"; };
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
    name = "git and git-flow are programs of the person";
    outcome = program_names plain_instance.contributions;
    expectation = [
      "git-with-svn"
      "gitflow"
    ];
  }
  {
    name = "git places its configuration and its attributes in the home";
    outcome = entry_paths "files" plain_instance.contributions;
    expectation = [
      ".config/git/config"
      ".config/git/attributes"
    ];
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
    name = "a signature with an agent of keys signs every commit and tag with its key";
    outcome = agent_source { inherit signature; };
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
    name = "the comparison of the default editor compares and merges for git";
    outcome = default_editor_source "neovim";
    expectation = editor_comparison_source "neovim";
  }
  {
    name = "the comparison follows the default editor";
    outcome = {
      programs = map difference_command editor_adapters;
      sources = map default_editor_source editor_adapters;
    };
    expectation = {
      programs = [
        [ "nvim" ]
        [ "code" ]
      ];
      sources = map editor_comparison_source editor_adapters;
    };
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
]

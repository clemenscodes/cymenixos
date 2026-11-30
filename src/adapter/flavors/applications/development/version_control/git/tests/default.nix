{ core, platform }:
let
  inherit (builtins) match readFile;
  inherit (core.module_system) filling type;
  fixture = import ../../../../../tests/fixture { inherit core platform; };
  inherit (fixture) instance program_names entry_paths;
  key = "development.version_control";
  port_node =
    platform.tree.nodes."flavors/applications/development/version_control";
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
  default_source = configuration_source plain_instance;
  section_presence =
    pattern: source: match "(.*\n)?${pattern}\n.*" (readFile source) != null;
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
  editor_source =
    editors:
    applications_source {
      development.version_control.adapter = "git";
      text = { inherit editors; };
    };
  default_editor_source =
    editor_adapter:
    editor_source {
      default_editor = "daily_editor";
      daily_editor.adapter = editor_adapter;
    };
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
      synchronization.adapter = "isync";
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
    outcome =
      section_presence
        "[[]user[]]\n\temail = \"alice@example.com\"\n\tname = \"Alice\""
        (stated_source {
          inherit author;
        });
    expectation = true;
  }
  {
    name = "the author alice prefers reaches alice and never bob";
    outcome = {
      alice = section_presence "\tname = \"Alice\"" (preference_source "alice");
      bob = section_presence "\tname = \"Alice\"" (preference_source "bob");
    };
    expectation = {
      alice = true;
      bob = false;
    };
  }
  {
    name = "a signature without an agent of keys signs nothing";
    outcome = section_presence ".*gpgSign.*" (stated_source {
      inherit signature;
    });
    expectation = false;
  }
  {
    name = "a signature with an agent of keys signs every commit and tag with its key";
    outcome = {
      commit = section_presence "[[]commit[]]\n\tgpgSign = true" (agent_source {
        inherit signature;
      });
      key = section_presence "\tsigningKey = \"ABCD1234\"" (agent_source {
        inherit signature;
      });
    };
    expectation = {
      commit = true;
      key = true;
    };
  }
  {
    name = "a forge adds its credentials to the configuration of git";
    outcome =
      section_presence
        (
          "[[]credential \"https://github.com\"[]]\n\thelper = \"\"\n"
          + "\thelper = \"[^\"]*/bin/gh auth git-credential\""
        )
        (stated_source {
          forges.github.adapter = "gh";
        });
    expectation = true;
  }
  {
    name = "the accounts of mail add their identities to git";
    outcome = section_presence ".*alice@example.com.*" mail_source;
    expectation = true;
  }
  {
    name = "the comparison of the default editor compares and merges for git";
    outcome = {
      difference = section_presence "[[]diff[]]\n\tguitool = \"editor\"\n\ttool = \"editor\"" (
        default_editor_source "neovim"
      );
      merge = section_presence "[[]merge[]]\n\tguitool = \"editor\"\n\ttool = \"editor\"" (
        default_editor_source "neovim"
      );
    };
    expectation = {
      difference = true;
      merge = true;
    };
  }
  {
    name = "the comparison follows the default editor";
    outcome = {
      neovim = section_presence "\tcmd = \"[^\"]*/bin/nvim -R .*" (
        default_editor_source "neovim"
      );
      vscode = section_presence "\tcmd = \"[^\"]*/bin/code --wait --diff .*" (
        default_editor_source "vscode"
      );
    };
    expectation = {
      neovim = true;
      vscode = true;
    };
  }
  {
    name = "editors without a default editor add no tool of comparison to git";
    outcome = section_presence ".*[[]difftool \"editor\"[]].*" (editor_source {
      daily_editor.adapter = "neovim";
    });
    expectation = false;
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

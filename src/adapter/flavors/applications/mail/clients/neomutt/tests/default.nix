{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins) filter match readFile;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    entry_paths
    file_source
    program_names
    ;
  client_node = cymenixos.tree.nodes."flavors/applications/mail/clients";
  adapter = client_node.adapters.neomutt;
  account = address: {
    inherit address;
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
  single_accounts = {
    default_account = "private";
    private = account "alice@example.com";
  };
  double_accounts = default_account: {
    inherit default_account;
    private = account "alice@example.com";
    work = account "alice@example.org";
  };
  client =
    {
      settings ? { },
      accounts ? single_accounts,
      terminal ? { },
      flavor ? { },
      exception ? { },
    }:
    instance {
      applications = terminal // {
        mail = {
          inherit accounts;
          synchronization.adapter = "isync";
          clients.daily_client = {
            adapter = "neomutt";
            adapters.neomutt = settings;
            appearance = exception;
          };
        };
      };
      inherit flavor;
      key = "mail.clients.daily_client";
    };
  catppuccin.appearance.theme.adapter = "catppuccin";
  themed_contributions =
    exception:
    (client {
      flavor = catppuccin;
      inherit exception;
    }).contributions;
  theme_path = ".config/neomutt/theme";
  red_accent.theme.palette.accent = "#ed8796";
  default_assembly = client { };
  inherit (default_assembly) contributions;
  double_contributions =
    default_account:
    (client { accounts = double_accounts default_account; }).contributions;
  kitty.terminal.adapter = "kitty";
  bindings =
    arguments:
    contribution.values [ "key_bindings" ] (client arguments).contributions;
  binding_command = binding: binding.command;
  account_presence = path: match ".config/neomutt/.*@.*" path != null;
  configuration_path = ".config/neomutt/neomuttrc";
  viewer_roles = {
    documents.viewer.adapter = "zathura";
    media.player.adapter = "mpv";
  };
  mailcap_line =
    pattern: outcome:
    match ".*\n(${pattern}[^\n]*)\n.*" (
      readFile (file_source ".config/neomutt/mailcap" outcome.contributions)
    );
  role_mailcap = client { terminal = viewer_roles; };
in
[
  {
    name = "a machine whose flavor names neomutt assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "neomutt places its configuration and every account in the home";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".config/neomutt/neomuttrc"
      ".config/neomutt/mailcap"
      ".config/neomutt/alice@example.com"
    ];
  }
  {
    name = "neomutt installs itself, abook and lynx";
    outcome = program_names contributions;
    expectation = [
      "neomutt"
      "abook"
      "lynx"
    ];
  }
  {
    name = "neomutt names no terminal command of its own by default";
    outcome =
      (filling {
        type = adapter.settings;
        value = { };
      }).terminal_command;
    expectation = null;
  }
  {
    name = "neomutt without a synchronization is an error of every user";
    outcome =
      map (stated_error: stated_error.variant)
        (instance {
          applications.mail = {
            accounts = single_accounts;
            clients.daily_client.adapter = "neomutt";
          };
          key = "mail.clients.daily_client";
        }).errors;
    expectation = [
      "dependency_absence"
      "dependency_absence"
    ];
  }
  {
    name = "neomutt binds no key without a terminal";
    outcome = bindings { };
    expectation = [ ];
  }
  {
    name = "neomutt starts in the terminal of its user with SUPER and E";
    outcome = bindings { terminal = kitty; };
    expectation = [
      {
        chord = {
          modifiers = [ "SUPER" ];
          key = "E";
        };
        command = "kitty neomutt";
        repetition = "single_activation";
        validity = "lock_exclusion";
      }
    ];
  }
  {
    name = "the terminal command of neomutt takes the place of the terminal";
    outcome = map binding_command (bindings {
      terminal = kitty;
      settings.terminal_command = "foot";
    });
    expectation = [ "foot neomutt" ];
  }
  {
    name = "the terminal command of neomutt binds its key without a terminal";
    outcome = map binding_command (bindings {
      settings.terminal_command = "foot";
    });
    expectation = [ "foot neomutt" ];
  }
  {
    name = "every account gets its file of neomutt";
    outcome = filter account_presence (
      entry_paths "files" (double_contributions "private")
    );
    expectation = [
      ".config/neomutt/alice@example.com"
      ".config/neomutt/alice@example.org"
    ];
  }
  {
    name = "the default account decides the configuration of neomutt";
    outcome =
      file_source configuration_path (double_contributions "private")
      == file_source configuration_path (double_contributions "work");
    expectation = false;
  }
  {
    name = "a terminal command of neomutt is a text";
    outcome = map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        value.terminal_command = [ "foot" ];
      }
    );
    expectation = [ "type_mismatch" ];
  }
  {
    name = "neomutt builds its colors from the theme of its user";
    outcome = entry_paths "files" (themed_contributions { });
    expectation = [
      ".config/neomutt/neomuttrc"
      ".config/neomutt/mailcap"
      ".config/neomutt/alice@example.com"
      theme_path
    ];
  }
  {
    name = "the theme changes the configuration of neomutt";
    outcome =
      file_source configuration_path contributions
      == file_source configuration_path (themed_contributions { });
    expectation = false;
  }
  {
    name = "an exception of the accent changes the colors of neomutt";
    outcome =
      file_source theme_path (themed_contributions { })
      == file_source theme_path (themed_contributions red_accent);
    expectation = false;
  }
  {
    name = "the mailcap of neomutt opens documents and media in the roles of its user";
    outcome = {
      document = mailcap_line "application/pdf;" role_mailcap;
      audio = mailcap_line "audio/[*];" role_mailcap;
    };
    expectation = {
      document = [ "application/pdf; zathura %s ;" ];
      audio = [ "audio/*; mpv %s ;" ];
    };
  }
  {
    name = "the mailcap of neomutt leaves out a role its user does not have";
    outcome = {
      document = mailcap_line "application/pdf;" default_assembly;
      audio = mailcap_line "audio/[*];" default_assembly;
      key = mailcap_line "application/pgp-keys;" default_assembly != null;
    };
    expectation = {
      document = null;
      audio = null;
      key = true;
    };
  }
]

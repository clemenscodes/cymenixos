{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling type;
  inherit (builtins) concatStringsSep filter match;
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
          synchronization = {
            default_synchronizer = "isync";
            adapter = [ "isync" ];
          };
          clients = {
            adapter = [ "neomutt" ];
            adapters.neomutt = settings;
            appearance = exception;
          };
        };
      };
      inherit flavor;
      key = "mail.clients.adapters.neomutt";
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
  kitty.terminal = {
    default_terminal = "kitty";
    adapter = [ "kitty" ];
  };
  bindings =
    arguments:
    contribution.values [ "key_bindings" ] (client arguments).contributions;
  binding_command = binding: binding.command;
  account_presence = path: match ".config/neomutt/.*@.*" path != null;
  configuration_path = ".config/neomutt/neomuttrc";
  viewer_roles = {
    documents.viewer = {
      default_viewer = "zathura";
      adapter = [ "zathura" ];
    };
    media.player = {
      default_player = "mpv";
      adapter = [ "mpv" ];
    };
  };
  inherit (cymenixos.packages)
    gnupg
    lynx
    util-linux
    writeText
    ;
  lynx_program = "${lynx}/bin/lynx";
  setsid_program = "${util-linux}/bin/setsid";
  gpg_program = "${gnupg}/bin/gpg";
  lynx_options = "-assume_charset=%{charset} -display_charset=utf-8 -dump -width=1024";
  text_lines = [
    "text/plain; $EDITOR %s ;"
  ];
  lynx_command = "${lynx_program} ${lynx_options} %s";
  html_dump_line = "text/html; ${lynx_command}; nametemplate=%s.html; copiousoutput;";
  key_lines = [
    "application/pgp-encrypted; ${gpg_program} -d '%s'; copiousoutput;"
    "application/pgp-keys; ${gpg_program} --import '%s'; copiousoutput;"
    "application/x-subrip; $EDITOR %s ;"
    ""
  ];
  role_lines = [
    "text/html; zathura %s ; nametemplate=%s.html"
    html_dump_line
    "image/*; zathura %s ;"
    "video/*; ${setsid_program} mpv %s &; copiousoutput"
    "audio/*; mpv %s ;"
    "application/pdf; zathura %s ;"
  ];
  mailcap_file = lines: writeText "mailcap" (concatStringsSep "\n" lines);
  role_mailcap_file = mailcap_file (text_lines ++ role_lines ++ key_lines);
  plain_mailcap_file = mailcap_file (
    text_lines ++ [ html_dump_line ] ++ key_lines
  );
  mailcap_source =
    outcome: file_source ".config/neomutt/mailcap" outcome.contributions;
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
    name = "neomutt without a synchronizer is an error of every user";
    outcome =
      map (stated_error: stated_error.variant)
        (instance {
          applications.mail = {
            accounts = single_accounts;
            clients.adapter = [ "neomutt" ];
          };
          key = "mail.clients.adapters.neomutt";
        }).errors;
    expectation = [
      "type_mismatch"
      "type_mismatch"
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
    outcome = mailcap_source role_mailcap;
    expectation = "${role_mailcap_file}";
  }
  {
    name = "the mailcap of neomutt leaves out a role its user does not have";
    outcome = mailcap_source default_assembly;
    expectation = "${plain_mailcap_file}";
  }
]

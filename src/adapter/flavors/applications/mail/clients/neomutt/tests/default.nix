{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling type;
  inherit (builtins) concatStringsSep filter match;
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
      password = fixture.secret;
    };
    servers = {
      submission.host = "smtp.example.com";
      retrieval.host = "imap.example.com";
    };
  };
  submission_node =
    submission: if submission == null then { } else { inherit submission; };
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
      region ? { },
      submission ? {
        adapter = [ "msmtp" ];
      },
    }:
    instance {
      applications = terminal // {
        mail = submission_node submission // {
          inherit accounts;
          synchronization = {
            default_synchronizer = "isync";
            adapter = [ "isync" ];
          };
          clients = {
            adapter = [ "neomutt" ];
            adapters.neomutt = settings;
            appearance = exception;
            inherit region;
          };
        };
      };
      inherit flavor;
      key = "mail.clients.adapters.neomutt";
    };
  catppuccin.appearance.theme.adapter = "catppuccin";
  themed_homes =
    exception:
    (client {
      flavor = catppuccin;
      inherit exception;
    }).realization.home;
  theme_path = ".config/neomutt/theme";
  red_accent.theme.palette.accent = "#ed8796";
  default_assembly = client { };
  homes = default_assembly.realization.home;
  double_homes =
    default_account:
    (client { accounts = double_accounts default_account; }).realization.home;
  kitty.terminal = {
    default_terminal = "kitty";
    adapter = [ "kitty" ];
  };
  bindings = arguments: (client arguments).interface.key_bindings;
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
    images.viewer = {
      default_viewer = "swayimg";
      adapter = [ "swayimg" ];
    };
  };
  launch_chord = {
    modifiers = [ "SUPER" ];
    key = "E";
  };
  launch_settings.chords.launching = launch_chord;
  inherit (cymenixos.packages)
    gnupg
    lynx
    util-linux
    xdg-utils
    writeText
    ;
  lynx_program = "${lynx}/bin/lynx";
  setsid_program = "${util-linux}/bin/setsid";
  gpg_program = "${gnupg}/bin/gpg";
  open_line = "text/html; ${xdg-utils}/bin/xdg-open %s ; nametemplate=%s.html";
  lynx_options = "-assume_charset=%{charset} -display_charset=utf-8 -dump";
  text_lines = [
    "text/plain; $EDITOR %s ;"
  ];
  editor_lines = editor: [ "text/plain; ${editor} %s ;" ];
  lynx_command = "${lynx_program} ${lynx_options} %s";
  html_dump_line = "text/html; ${lynx_command}; nametemplate=%s.html; copiousoutput;";
  width_command = "${lynx_program} ${lynx_options} -width=1024 %s";
  width_dump_line = "text/html; ${width_command}; nametemplate=%s.html; copiousoutput;";
  key_agent_lines = [
    "application/pgp-encrypted; ${gpg_program} -d '%s'; copiousoutput;"
    "application/pgp-keys; ${gpg_program} --import '%s'; copiousoutput;"
  ];
  subtitle_lines = editor: [
    "application/x-subrip; ${editor} %s ;"
    ""
  ];
  key_lines = subtitle_lines "$EDITOR";
  role_lines = [
    open_line
    html_dump_line
    "image/*; swayimg %s ;"
    "video/*; ${setsid_program} mpv %s &; copiousoutput"
    "audio/*; mpv %s ;"
    "application/pdf; zathura %s ;"
  ];
  mailcap_file = lines: writeText "mailcap" (concatStringsSep "\n" lines);
  role_mailcap_file = mailcap_file (text_lines ++ role_lines ++ key_lines);
  plain_mailcap_file = mailcap_file (
    text_lines ++ [ html_dump_line ] ++ key_lines
  );
  width_mailcap_file = mailcap_file (
    text_lines ++ [ width_dump_line ] ++ key_lines
  );
  mailcap_source =
    outcome: file_source ".config/neomutt/mailcap" outcome.realization.home;
  opening_role.associations = {
    adapter = "xdg_mime";
    opening.adapter = "xdg_open";
  };
  role_mailcap = client { terminal = viewer_roles // opening_role; };
  agent_mailcap = client { terminal.keys.agent.adapter = [ "gnupg" ]; };
  agent_mailcap_file = mailcap_file (
    text_lines ++ [ html_dump_line ] ++ key_agent_lines ++ key_lines
  );
  editor_mailcap_file =
    editor:
    mailcap_file (
      editor_lines editor ++ [ html_dump_line ] ++ subtitle_lines editor
    );
  neovim_role.text.editors = {
    default_editor = "neovim";
    adapter = [ "neovim" ];
  };
  region_flavor.region = {
    adapter = "glibc";
    language = "de_DE.UTF-8";
  };
  configuration =
    outcome: file_source configuration_path outcome.realization.home;
  date_settings.date_format = "%y/%m/%d %I:%M%p";
  absent_region = null;
  regional_client =
    arguments:
    client (
      {
        flavor = region_flavor;
      }
      // arguments
    );
  account_path = ".config/neomutt/alice@example.com";
  stated_source =
    path: settings:
    file_source path (client { inherit settings; }).realization.home;
  default_settings = filling {
    type = adapter.settings;
    value = { };
  };
in
[
  {
    name = "a machine whose flavor names neomutt assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "neomutt places its configuration and every account in the home";
    outcome = entry_paths "files" homes;
    expectation = [
      ".config/neomutt/neomuttrc"
      ".config/neomutt/mailcap"
      ".config/neomutt/alice@example.com"
    ];
  }
  {
    name = "neomutt installs itself, abook and lynx";
    outcome = program_names homes;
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
    name = "neomutt submits through the submitters of mail";
    outcome = adapter.dependencies.submitters.element.port.key;
    expectation = "flavors.(flavor).applications.mail.submission";
  }
  {
    name = "neomutt without a submitter of mail assembles without errors";
    outcome =
      map cymenixos.error.description
        (client {
          submission = null;
        }).errors;
    expectation = [ ];
  }
  {
    name = "the file of an account names the submitter only where the account has one";
    outcome =
      file_source account_path homes == file_source account_path
        (client {
          submission = null;
        }).realization.home;
    expectation = false;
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
    outcome = bindings { settings = launch_settings; };
    expectation = [ ];
  }
  {
    name = "neomutt binds no key without a chord of its launch";
    outcome = bindings { terminal = kitty; };
    expectation = [ ];
  }
  {
    name = "the chord of the launch starts neomutt in the terminal of its user";
    outcome = bindings {
      terminal = kitty;
      settings = launch_settings;
    };
    expectation = [
      {
        chord = launch_chord;
        command = "kitty neomutt";
        repetition = false;
        lock_validity = false;
      }
    ];
  }
  {
    name = "the terminal command of neomutt takes the place of the terminal";
    outcome = map binding_command (bindings {
      terminal = kitty;
      settings = launch_settings // {
        terminal_command = "foot";
      };
    });
    expectation = [ "foot neomutt" ];
  }
  {
    name = "the terminal command of neomutt binds its key without a terminal";
    outcome = map binding_command (bindings {
      settings = launch_settings // {
        terminal_command = "foot";
      };
    });
    expectation = [ "foot neomutt" ];
  }
  {
    name = "neomutt names no chord of its launch by default";
    outcome =
      (filling {
        type = adapter.settings;
        value = { };
      }).chords.launching;
    expectation = null;
  }
  {
    name = "every account gets its file of neomutt";
    outcome = filter account_presence (
      entry_paths "files" (double_homes "private")
    );
    expectation = [
      ".config/neomutt/alice@example.com"
      ".config/neomutt/alice@example.org"
    ];
  }
  {
    name = "the default account decides the configuration of neomutt";
    outcome =
      file_source configuration_path (double_homes "private")
      == file_source configuration_path (double_homes "work");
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
    outcome = entry_paths "files" (themed_homes { });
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
      file_source configuration_path homes
      == file_source configuration_path (themed_homes { });
    expectation = false;
  }
  {
    name = "an exception of the accent changes the colors of neomutt";
    outcome =
      file_source theme_path (themed_homes { })
      == file_source theme_path (themed_homes red_accent);
    expectation = false;
  }
  {
    name = "an absence of the theme in its exception keeps the colors of neomutt";
    outcome = {
      paths = entry_paths "files" (themed_homes {
        theme = null;
      });
      configuration =
        file_source configuration_path homes == file_source configuration_path
          (themed_homes {
            theme = null;
          });
    };
    expectation = {
      paths = [
        ".config/neomutt/neomuttrc"
        ".config/neomutt/mailcap"
        ".config/neomutt/alice@example.com"
      ];
      configuration = true;
    };
  }
  {
    name = "the mailcap of neomutt opens HTML, documents and media in the roles of its user";
    outcome = mailcap_source role_mailcap;
    expectation = "${role_mailcap_file}";
  }
  {
    name = "the mailcap of neomutt decrypts and imports keys through the agent of keys of its user";
    outcome = mailcap_source agent_mailcap;
    expectation = "${agent_mailcap_file}";
  }
  {
    name = "the mailcap of neomutt leaves out a role its user does not have";
    outcome = mailcap_source default_assembly;
    expectation = "${plain_mailcap_file}";
  }
  {
    name = "neomutt keeps the sidebar, deletion and checking of NeoMutt by default";
    outcome = {
      inherit (default_settings) sidebar deletion checking;
    };
    expectation = {
      sidebar = {
        visibility = false;
        width = 30;
      };
      deletion.confirmation = true;
      checking.interval.milliseconds = 5000;
    };
  }
  {
    name = "a declared sidebar changes the file of every account of neomutt";
    outcome =
      stated_source account_path {
        sidebar = {
          visibility = true;
          width = 22;
        };
      } == file_source account_path homes;
    expectation = false;
  }
  {
    name = "a declared deletion and checking change the configuration of neomutt";
    outcome = {
      deletion =
        stated_source configuration_path { deletion.confirmation = false; }
        == file_source configuration_path homes;
      checking =
        stated_source configuration_path {
          checking.interval.milliseconds = 60000;
        } == file_source configuration_path homes;
    };
    expectation = {
      deletion = false;
      checking = false;
    };
  }
  {
    name = "neomutt edits in the EDITOR that the default editor of its user sets";
    outcome = {
      mailcap = mailcap_source (client {
        terminal = neovim_role;
      });
      configuration =
        configuration (client {
          terminal = neovim_role;
        }) == configuration default_assembly;
    };
    expectation = {
      mailcap = "${editor_mailcap_file "$EDITOR"}";
      configuration = true;
    };
  }
  {
    name = "the editor command of neomutt takes the place of the editor of its user";
    outcome = mailcap_source (client {
      terminal = neovim_role;
      settings.editor_command = "hx";
    });
    expectation = "${editor_mailcap_file "hx"}";
  }
  {
    name = "the region of its user changes the dates of neomutt";
    outcome = configuration (regional_client { }) == configuration default_assembly;
    expectation = false;
  }
  {
    name = "the clock of the region decides the dates of neomutt";
    outcome =
      configuration (regional_client {
        flavor.region = region_flavor.region // {
          clock.hour_cycle = "twelve_hour_cycle";
        };
      }) == configuration (regional_client { });
    expectation = false;
  }
  {
    name = "the date format of neomutt takes the place of the region";
    outcome =
      configuration (regional_client {
        settings = date_settings;
      }) == configuration (client {
        settings = date_settings;
      });
    expectation = true;
  }
  {
    name = "an absence of the region in its exception keeps the dates of neomutt";
    outcome =
      configuration (regional_client {
        region = absent_region;
      }) == configuration default_assembly;
    expectation = true;
  }
  {
    name = "neomutt offers its command in the terminal of its user as its application";
    outcome = {
      plain = {
        inherit (default_assembly.interface) default_selection;
        inherit (default_assembly.interface.application) command;
        naming = default_assembly.realization ? applications;
      };
      terminal = (client { terminal = kitty; }).interface.application.command;
    };
    expectation = {
      plain = {
        command = "neomutt";
        naming = false;
        default_selection = false;
      };
      terminal = "kitty neomutt";
    };
  }
  {
    name = "neomutt is the default client of mail that its node names";
    outcome =
      (instance {
        applications.mail = {
          accounts = single_accounts;
          synchronization = {
            default_synchronizer = "isync";
            adapter = [ "isync" ];
          };
          clients = {
            adapter = [ "neomutt" ];
            default_client = "neomutt";
          };
        };
        key = "mail.clients.adapters.neomutt";
      }).interface.default_selection;
    expectation = true;
  }
  {
    name = "the width of the HTML of neomutt reaches lynx";
    outcome = mailcap_source (client {
      settings.html.width = 1024;
    });
    expectation = "${width_mailcap_file}";
  }
]

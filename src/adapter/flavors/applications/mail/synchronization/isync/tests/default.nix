{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling;
  inherit (builtins)
    storeDir
    filter
    fromJSON
    unsafeDiscardStringContext
    head
    mapAttrs
    match
    ;
  inherit (cymenixos.ports.flavors.applications) mail;
  inherit (cymenixos.packages) writeText;
  inherit (fixture)
    instance
    entry_paths
    file_source
    second_capture
    program_names
    ;
  file_text = _: text: text;
  script_text = script: {
    type = "derivation";
    outPath = script.text;
    meta.mainProgram = script.name;
  };
  text_packages = cymenixos.packages // {
    writeText = file_text;
    writeShellApplication = script_text;
  };
  text_cymenixos = cymenixos // {
    packages = text_packages;
  };
  text_isync = import ../. { cymenixos = text_cymenixos; };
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
  private_account = account "alice@example.com";
  work_account = account "alice@example.org";
  synchronization =
    {
      node ? { },
      accounts ? {
        default_account = "private";
        private = private_account;
      },
    }:
    instance {
      applications.mail = {
        inherit accounts;
        synchronization = {
          adapter = [ "isync" ];
          default_synchronizer = "isync";
        }
        // node;
      };
      key = "mail.synchronization.adapters.isync";
    };
  double_accounts = default_account: {
    inherit default_account;
    private = private_account;
    work = work_account;
  };
  default_assembly = synchronization { };
  inherit (default_assembly) interface;
  homes = default_assembly.realization.home;
  account_filling =
    _: value:
    filling {
      type = mail.accounts.settings;
      inherit value;
    };
  text_interface =
    {
      node ? { },
      accounts ? {
        default_account = "private";
        private = private_account;
      },
      notifications ? null,
    }:
    let
      inherit (accounts) default_account;
      account_entries = removeAttrs accounts [ "default_account" ];
      outcome = text_isync.implementation {
        node = filling {
          type = mail.synchronization.settings;
          value = node;
        };
        dependencies = {
          accounts = {
            entries = mapAttrs account_filling account_entries;
            settings = { inherit default_account; };
          };
          inherit notifications;
          secrets = fixture.secret_publications;
        };
        entries = {
          user = "alice";
          adapter = "isync";
        };
      };
    in
    outcome.interface;
  text_homes = arguments: (text_interface arguments).realization.home;
  synchronization_text = file_source ".config/isyncrc" (text_homes { });
  password_command = head (
    match ".*\nPassCmd \"([^\n]*)\"\n.*" synchronization_text
  );
  double_homes =
    default_account:
    let
      accounts = double_accounts default_account;
    in
    (synchronization {
      inherit accounts;
      node = inbox_push;
    }).realization.home;
  inbox_push.push.folders = [ "Inbox" ];
  arrival_notification.push = inbox_push.push // {
    notification = {
      summary = "Mail";
      body = "Mail received";
    };
  };
  starttls_account = private_account // {
    servers = {
      submission = {
        host = "smtp.example.com";
        port = 587;
        encryption = "starttls";
        authentication.mechanism = "plain";
      };
      retrieval = {
        host = "imap.example.com";
        port = 143;
        encryption = "starttls";
        authentication.mechanism = "login";
      };
    };
  };
  starttls_homes =
    node:
    text_homes {
      inherit node;
      accounts = {
        default_account = "private";
        private = starttls_account;
      };
    };
  isync_path = ".config/isyncrc";
  watch_path = ".config/imapnotify/imapnotify-alice-example.com-config.json";
  watch_configuration =
    stated_homes:
    fromJSON (unsafeDiscardStringContext (file_source watch_path stated_homes));
  arrival_program =
    node:
    (watch_configuration (text_homes {
      inherit node;
    })).onNewMailPost;
  center.sender = "/bin/notify-send";
  center_arrival_program =
    node:
    (watch_configuration (text_homes {
      inherit node;
      notifications = center;
    })).onNewMailPost;
  service_names =
    stated_homes:
    map entry_name (
      cymenixos.linux.field_values [
        "session"
        "services"
        "login"
      ] stated_homes
    );
  double_text_homes =
    default_account:
    let
      accounts = double_accounts default_account;
    in
    text_homes { inherit accounts; };
  entry_name = entry: entry.name;
  entry_value = entry: entry.value;
  persistent_paths = cymenixos.linux.field_values [
    "persistence"
    "directories"
  ];
  private_paths =
    directories:
    let
      private_presence = directory: directory.mode == "0700";
    in
    map (directory: directory.path) (filter private_presence directories);
  file_value =
    path: pattern: stated_homes:
    let
      text = file_source path stated_homes;
    in
    second_capture (match "(.*\n)?${pattern}(\n.*)?" text);
  service_pause = node: match ".*sleep ([0-9]+)\n.*" (service_program node);
  index_path = ".config/notmuch/default/config";
  service_program =
    node:
    let
      services =
        cymenixos.linux.field_values
          [
            "session"
            "services"
            "login"
          ]
          (text_homes {
            inherit node;
          });
    in
    (head services).invocation.program;
in
[
  {
    name = "a machine whose flavor names isync assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "the configuration of isync in the machine is the text of its implementation";
    outcome = file_source ".config/isyncrc" homes;
    expectation = "${writeText "isyncrc" synchronization_text}";
  }
  {
    name = "isync writes its configuration in the home";
    outcome = entry_paths "files" homes;
    expectation = [
      ".config/isyncrc"
      ".config/notmuch/default/config"
    ];
  }
  {
    name = "isync writes a watch of every account where the port pushes folders";
    outcome =
      entry_paths "files"
        (synchronization { node = inbox_push; }).realization.home;
    expectation = [
      ".config/isyncrc"
      ".config/notmuch/default/config"
      watch_path
    ];
  }
  {
    name = "isync watches no folder and starts only the synchronization by default";
    outcome = service_names homes;
    expectation = [ "mail_synchronization" ];
  }
  {
    name = "the watch of isync waits on the folders the port pushes";
    outcome =
      (watch_configuration (text_homes {
        node = inbox_push;
      })).boxes;
    expectation = [ "Inbox" ];
  }
  {
    name = "the watch of isync verifies the certificate of its server";
    outcome =
      (watch_configuration (text_homes {
        node = inbox_push;
      })).tlsOptions;
    expectation = {
      rejectUnauthorized = true;
      starttls = false;
    };
  }
  {
    name = "the watch of isync turns on TLS through STARTTLS where the server asks for it";
    outcome = (watch_configuration (starttls_homes inbox_push)).tlsOptions;
    expectation = {
      rejectUnauthorized = true;
      starttls = true;
    };
  }
  {
    name = "isync notifies the desktop of no arrival by default";
    outcome = match ".*notify-send.*" (arrival_program inbox_push);
    expectation = null;
  }
  {
    name = "isync notifies an arrival through the sender of the center of the notifications";
    outcome =
      match ".*\n/bin/notify-send Mail 'Mail received'\n.*" (
        center_arrival_program arrival_notification
      ) != null;
    expectation = true;
  }
  {
    name = "isync beside a center of the notifications announces nothing to the panel";
    outcome =
      (text_interface {
        node = arrival_notification;
        notifications = center;
      }).announcement;
    expectation = null;
  }
  {
    name = "isync without a center sends nothing itself and lets the panel announce the arrival";
    outcome = {
      sender = match ".*notify-send.*" (arrival_program arrival_notification);
      inherit (text_interface { node = arrival_notification; }) announcement;
    };
    expectation = {
      sender = null;
      announcement = {
        summary = "Mail";
        body = "Mail received";
      };
    };
  }
  {
    name = "isync gives the panel its mailbox directory through its interface";
    outcome = (text_interface { }).mailbox_directory;
    expectation = ".local/share/mail";
  }
  {
    name = "isync retrieves over IMAPS by default";
    outcome = file_value isync_path "TLSType ([^\n]*)" (text_homes { });
    expectation = "IMAPS";
  }
  {
    name = "isync turns on TLS through STARTTLS for a server of STARTTLS";
    outcome = {
      retrieval = file_value isync_path "TLSType ([^\n]*)" (starttls_homes { });
      port = file_value isync_path "Port ([^\n]*)" (starttls_homes { });
    };
    expectation = {
      retrieval = "STARTTLS";
      port = "143";
    };
  }
  {
    name = "isync picks the mechanism of a login by default";
    outcome = file_value isync_path "AuthMechs ([^\n]*)" (text_homes { });
    expectation = "*";
  }
  {
    name = "the mechanism of the server of the retrieval reaches isync";
    outcome = file_value isync_path "AuthMechs ([^\n]*)" (starttls_homes { });
    expectation = "LOGIN";
  }
  {
    name = "isync retains every message by default";
    outcome = file_value isync_path "MaxMessages ([^\n]*)" (text_homes { });
    expectation = "0";
  }
  {
    name = "the retention of the port limits the messages isync retains";
    outcome = file_value isync_path "MaxMessages ([^\n]*)" (text_homes {
      node.retention.messages = 10000;
    });
    expectation = "10000";
  }
  {
    name = "isync installs its programs";
    outcome = program_names homes;
    expectation = [
      "isync"
      "notmuch"
      "openssl"
      "mailcap"
    ];
  }
  {
    name = "isync creates the mailbox directory and one for every account";
    outcome = entry_paths "directories" homes;
    expectation = [
      ".local/share/mail"
      ".local/share/mail/alice@example.com"
    ];
  }
  {
    name = "isync retains the mailbox directory";
    outcome = persistent_paths homes;
    expectation = [ ".local/share/mail" ];
  }
  {
    name = "isync starts the synchronization and a watch of every account where the port pushes";
    outcome = service_names (double_homes "private");
    expectation = [
      "mail_synchronization"
      "imapnotify_alice-example.com"
      "imapnotify_alice-example.org"
    ];
  }
  {
    name = "isync sets the variables of the session for notmuch";
    outcome = map entry_name (
      cymenixos.linux.field_values [
        "session"
        "variables"
      ] homes
    );
    expectation = [
      "NOTMUCH_CONFIG"
      "NMBGIT"
    ];
  }
  {
    name = "isync names the paths of notmuch by their location in the home";
    outcome = map entry_value (
      cymenixos.linux.field_values [
        "session"
        "variables"
      ] homes
    );
    expectation = [
      "/home/alice/.config/notmuch/default/config"
      "/home/alice/.local/share/notmuch/nmbug"
    ];
  }
  {
    name = "every account of isync gets a private directory of its mailboxes";
    outcome = private_paths (
      cymenixos.linux.field_values [ "directories" ] (double_homes "private")
    );
    expectation = [
      ".local/share/mail/alice@example.com"
      ".local/share/mail/alice@example.org"
    ];
  }
  {
    name = "the mailbox directory of the port writes the mail";
    outcome =
      persistent_paths
        (synchronization {
          node.mailbox_directory = "Mail";
        }).realization.home;
    expectation = [ "Mail" ];
  }
  {
    name = "the program that synchronizes pauses for the interval between two runs";
    outcome = service_pause { interval.milliseconds = 60000; };
    expectation = [ "60" ];
  }
  {
    name = "the default account is the primary address of notmuch";
    outcome = {
      private = file_value index_path "primary_email=([^\n]*)" (
        double_text_homes "private"
      );
      work = file_value index_path "primary_email=([^\n]*)" (
        double_text_homes "work"
      );
    };
    expectation = {
      private = "alice@example.com";
      work = "alice@example.org";
    };
  }
  {
    name = "the interface offers the mailbox directory relative to the home";
    outcome = interface.mailbox_directory;
    expectation = ".local/share/mail";
  }
  {
    name = "the interface of isync offers no program that submits mail";
    outcome = interface ? submission_program;
    expectation = false;
  }
  {
    name = "isync without accounts of mail is an error of every user";
    outcome =
      map (stated_error: stated_error.variant)
        (instance {
          applications.mail.synchronization = {
            default_synchronizer = "isync";
            adapter = [ "isync" ];
          };
          key = "mail.synchronization.adapters.isync";
        }).errors;
    expectation = [
      "dependency_absence"
      "dependency_absence"
    ];
  }
  {
    name = "isync offers the password of every account as a secret of the account";
    outcome = cymenixos.linux.field_values [ "secrets" ] homes;
    expectation = [
      {
        name = "mail/private/password";
        source = "${fixture.secret}";
        owner = "alice";
        mode = "0400";
        provision_path = null;
      }
    ];
  }
  {
    name = "isync reads the password of an account with cat, never with a viewer of text";
    outcome =
      match (
        "${storeDir}/[^/]*-coreutils-[^/]*/bin/cat"
        + " ${fixture.published_secret "alice" "mail/private/password"}"
      ) password_command != null;
    expectation = true;
  }
]

{ cymenixos, platform }:
let
  inherit (cymenixos) contribution filling;
  inherit (builtins)
    storeDir
    filter
    head
    mapAttrs
    match
    ;
  inherit (cymenixos.ports.flavors.applications) mail;
  inherit (cymenixos.packages) writeText;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    entry_paths
    file_source
    implementation_values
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
      password_file = "/run/secrets/mail";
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
  inherit (default_assembly) contributions interface;
  account_filling =
    _: value:
    filling {
      type = mail.accounts.settings;
      inherit value;
    };
  text_contributions =
    {
      node ? { },
      accounts ? {
        default_account = "private";
        private = private_account;
      },
    }:
    let
      inherit (accounts) default_account;
      account_entries = removeAttrs accounts [ "default_account" ];
      outcome = text_isync.implementation {
        node = filling {
          type = mail.synchronization.settings;
          value = node;
        };
        dependencies.accounts = {
          entries = mapAttrs account_filling account_entries;
          settings = { inherit default_account; };
        };
        entries = {
          user = "alice";
          adapter = "isync";
        };
      };
    in
    implementation_values outcome;
  synchronization_text = file_source ".config/isyncrc" (text_contributions { });
  password_command = head (
    match ".*\nPassCmd \"([^\n]*)\"\n.*" synchronization_text
  );
  double_contributions =
    default_account:
    let
      accounts = double_accounts default_account;
    in
    (synchronization { inherit accounts; }).contributions;
  double_text_contributions =
    default_account:
    let
      accounts = double_accounts default_account;
    in
    text_contributions { inherit accounts; };
  msmtp_pattern = "/nix/store/[a-z0-9]+-msmtp-[0-9.]+/bin/msmtp";
  entry_name = entry: entry.name;
  entry_value = entry: entry.value;
  persistent_paths = contribution.values [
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
    path: pattern: stated_contributions:
    let
      text = file_source path stated_contributions;
    in
    second_capture (match "(.*\n)?${pattern}(\n.*)?" text);
  service_pause = node: match ".*sleep ([0-9]+)\n.*" (service_program node);
  index_path = ".config/notmuch/default/config";
  submission_path = ".config/msmtp/config";
  service_program =
    node:
    let
      services =
        contribution.values
          [
            "session"
            "services"
            "login"
          ]
          (text_contributions {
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
    outcome = file_source ".config/isyncrc" contributions;
    expectation = "${writeText "isyncrc" synchronization_text}";
  }
  {
    name = "isync places its configuration in the home";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".config/isyncrc"
      ".config/msmtp/config"
      ".config/notmuch/default/config"
      ".config/imapnotify/imapnotify-alice-example.com-config.json"
    ];
  }
  {
    name = "isync installs its programs";
    outcome = program_names contributions;
    expectation = [
      "isync"
      "msmtp"
      "notmuch"
      "openssl"
      "mailcap"
    ];
  }
  {
    name = "isync creates the mailbox directory and one for every account";
    outcome = entry_paths "directories" contributions;
    expectation = [
      ".local/share/mail"
      ".local/share/mail/alice@example.com"
    ];
  }
  {
    name = "isync keeps the mailbox directory";
    outcome = persistent_paths contributions;
    expectation = [ ".local/share/mail" ];
  }
  {
    name = "isync starts the synchronization and a watch of every inbox";
    outcome = map entry_name (
      contribution.values [
        "session"
        "services"
        "login"
      ] (double_contributions "private")
    );
    expectation = [
      "mail_synchronization"
      "imapnotify_alice-example.com"
      "imapnotify_alice-example.org"
    ];
  }
  {
    name = "isync sets the variables of the session for msmtp and notmuch";
    outcome = map entry_name (
      contribution.values [
        "session"
        "variables"
      ] contributions
    );
    expectation = [
      "MSMTPQ_Q"
      "MSMTPQ_LOG"
      "NOTMUCH_CONFIG"
      "NMBGIT"
    ];
  }
  {
    name = "isync names the paths of msmtp and notmuch by their place in the home";
    outcome = map entry_value (
      contribution.values [
        "session"
        "variables"
      ] contributions
    );
    expectation = [
      "/home/alice/.local/share/msmtp/queue"
      "/home/alice/.local/share/msmtp/queue.log"
      "/home/alice/.config/notmuch/default/config"
      "/home/alice/.local/share/notmuch/nmbug"
    ];
  }
  {
    name = "every account of isync gets a private directory of its mailboxes";
    outcome = private_paths (
      contribution.values [ "directories" ] (double_contributions "private")
    );
    expectation = [
      ".local/share/mail/alice@example.com"
      ".local/share/mail/alice@example.org"
    ];
  }
  {
    name = "the mailbox directory of the port places the mail";
    outcome =
      persistent_paths
        (synchronization {
          node.mailbox_directory = "Mail";
        }).contributions;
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
        double_text_contributions "private"
      );
      work = file_value index_path "primary_email=([^\n]*)" (
        double_text_contributions "work"
      );
    };
    expectation = {
      private = "alice@example.com";
      work = "alice@example.org";
    };
  }
  {
    name = "the default account is the default of msmtp";
    outcome = {
      private = file_value submission_path "account default : ([^\n]*)" (
        double_text_contributions "private"
      );
      work = file_value submission_path "account default : ([^\n]*)" (
        double_text_contributions "work"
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
    name = "the interface names msmtp as the program that submits mail";
    outcome = match msmtp_pattern interface.submission_program;
    expectation = [ ];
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
    name = "isync reads a relative password file below the home of its user";
    outcome =
      let
        relative_account = private_account // {
          login = private_account.login // {
            password_file = ".config/secrets/mail";
          };
        };
        text = file_source ".config/isyncrc" (text_contributions {
          accounts = {
            default_account = "private";
            private = relative_account;
          };
        });
      in
      match ".*\nPassCmd \"[^\n]* /home/alice/.config/secrets/mail\"\n.*" text
      != null;
    expectation = true;
  }
  {
    name = "isync reads the password of an account with cat, never with a viewer of text";
    outcome =
      match "${storeDir}/[^/]*-coreutils-[^/]*/bin/cat /run/secrets/mail" password_command
      != null;
    expectation = true;
  }
]

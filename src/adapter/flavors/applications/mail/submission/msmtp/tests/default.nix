{
  cymenixos,
  fixture,
}:
let
  inherit (cymenixos) filling;
  inherit (builtins)
    mapAttrs
    match
    storeDir
    ;
  inherit (cymenixos.ports.flavors.applications) mail;
  inherit (fixture)
    instance
    entry_paths
    file_source
    second_capture
    program_names
    ;
  file_text = _: text: text;
  text_packages = cymenixos.packages // {
    writeText = file_text;
  };
  text_cymenixos = cymenixos // {
    packages = text_packages;
  };
  text_msmtp = import ../. { cymenixos = text_cymenixos; };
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
  single_accounts = {
    default_account = "private";
    private = private_account;
  };
  submission =
    {
      node ? { },
      accounts ? single_accounts,
    }:
    instance {
      applications.mail = {
        inherit accounts;
        submission = {
          adapter = [ "msmtp" ];
        }
        // node;
      };
      key = "mail.submission.adapters.msmtp";
    };
  default_assembly = submission { };
  inherit (default_assembly) interface;
  homes = default_assembly.realization.home;
  account_filling =
    _: value:
    filling {
      type = mail.accounts.settings;
      inherit value;
    };
  text_homes =
    accounts:
    let
      inherit (accounts) default_account;
      account_entries = removeAttrs accounts [ "default_account" ];
      outcome = text_msmtp.implementation {
        node = filling {
          type = mail.submission.settings;
          value = { };
        };
        settings = filling {
          type = text_msmtp.settings;
          value = { };
        };
        dependencies.accounts = {
          entries = mapAttrs account_filling account_entries;
          settings = { inherit default_account; };
        };
        dependencies.secrets = fixture.secret_publications;
        entries = {
          user = "alice";
          adapter = "msmtp";
        };
      };
    in
    outcome.interface.realization.home;
  double_homes =
    default_account:
    text_homes {
      inherit default_account;
      private = private_account;
      work = work_account;
    };
  starttls_homes = text_homes {
    default_account = "private";
    private = private_account // {
      servers = {
        submission = {
          host = "smtp.example.com";
          port = 587;
          encryption = "starttls";
          authentication.mechanism = "plain";
        };
        retrieval.host = "imap.example.com";
      };
    };
  };
  configuration_path = ".config/msmtp/config";
  file_value =
    pattern: stated_homes:
    let
      text = file_source configuration_path stated_homes;
    in
    second_capture (match "(.*\n)?${pattern}(\n.*)?" text);
  default_homes = text_homes single_accounts;
  entry_name = entry: entry.name;
  entry_value = entry: entry.value;
  session_values =
    projection:
    map projection (
      cymenixos.linux.field_values [
        "session"
        "variables"
      ] homes
    );
  cat_pattern = "${storeDir}/[^/]*-coreutils-[^/]*/bin/cat";
in
[
  {
    name = "a machine whose flavor names msmtp assembles without errors";
    outcome = map cymenixos.error.description default_assembly.errors;
    expectation = [ ];
  }
  {
    name = "msmtp writes its configuration in the home";
    outcome = entry_paths "files" homes;
    expectation = [ configuration_path ];
  }
  {
    name = "msmtp installs msmtp alone";
    outcome = program_names homes;
    expectation = [ "msmtp" ];
  }
  {
    name = "msmtp submits over implicit TLS by default";
    outcome = file_value "tls_starttls ([^\n]*)" default_homes;
    expectation = "off";
  }
  {
    name = "msmtp turns on TLS through STARTTLS for a server of STARTTLS";
    outcome = {
      starttls = file_value "tls_starttls ([^\n]*)" starttls_homes;
      port = file_value "port ([^\n]*)" starttls_homes;
    };
    expectation = {
      starttls = "on";
      port = "587";
    };
  }
  {
    name = "msmtp picks the mechanism of a login by default";
    outcome = file_value "auth ([^\n]*)" default_homes;
    expectation = "on";
  }
  {
    name = "the mechanism of the server of the submission reaches msmtp";
    outcome = file_value "auth ([^\n]*)" starttls_homes;
    expectation = "plain";
  }
  {
    name = "the default account is the default of msmtp";
    outcome = {
      private = file_value "account default : ([^\n]*)" (double_homes "private");
      work = file_value "account default : ([^\n]*)" (double_homes "work");
    };
    expectation = {
      private = "alice@example.com";
      work = "alice@example.org";
    };
  }
  {
    name = "msmtp reads the password of an account with cat";
    outcome =
      match "${cat_pattern} ${fixture.published_secret "alice" "mail/private/password"}" (
        file_value "passwordeval \"([^\n]*)\"" default_homes
      ) != null;
    expectation = true;
  }
  {
    name = "msmtp offers the password of every account as a secret of the account";
    outcome = cymenixos.linux.field_values [ "secrets" ] default_homes;
    expectation = [
      {
        name = "mail/private/password";
        source = "${fixture.secret}";
        owner = "alice";
      }
    ];
  }
  {
    name = "msmtp sets the variables of the session for its queue";
    outcome = session_values entry_name;
    expectation = [
      "MSMTPQ_Q"
      "MSMTPQ_LOG"
    ];
  }
  {
    name = "msmtp names its queue by its location in the home";
    outcome = session_values entry_value;
    expectation = [
      "/home/alice/.local/share/msmtp/queue"
      "/home/alice/.local/share/msmtp/queue.log"
    ];
  }
  {
    name = "the interface names msmtp as the program that submits mail";
    outcome =
      match "${storeDir}/[a-z0-9]+-msmtp-[0-9.]+/bin/msmtp" interface.program != null;
    expectation = true;
  }
  {
    name = "msmtp states no default where the node names no default submitter";
    outcome = interface.default_selection;
    expectation = false;
  }
  {
    name = "the default submitter states its interface as the default";
    outcome =
      (submission {
        node.default_submitter = "msmtp";
      }).interface.default_selection;
    expectation = true;
  }
  {
    name = "msmtp without accounts of mail is an error of every user";
    outcome =
      map (stated_error: stated_error.variant)
        (instance {
          applications.mail.submission.adapter = [ "msmtp" ];
          key = "mail.submission.adapters.msmtp";
        }).errors;
    expectation = [
      "dependency_absence"
      "dependency_absence"
    ];
  }
]

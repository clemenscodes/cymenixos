{ cymenixos, platform }:
let
  inherit (cymenixos) contribution type;
  inherit (cymenixos.packages) lib writeText;
  inherit (builtins)
    attrNames
    concatStringsSep
    foldl'
    hashString
    toJSON
    ;
  inherit (lib) concatMapStrings optionalAttrs;
  fixture = import ../../../../../tests/fixture { inherit cymenixos platform; };
  inherit (fixture)
    instance
    entry_paths
    file_source
    program_names
    ;
  client_node = cymenixos.tree.nodes."flavors/applications/mail/clients";
  adapter = client_node.adapters.thunderbird;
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
      profile_name ? "default",
      accounts ? single_accounts,
      flavor ? { },
      exception ? { },
    }:
    instance {
      applications.mail = {
        inherit accounts;
        clients.daily_client = {
          adapter = "thunderbird";
          adapters.thunderbird = { inherit profile_name; };
          appearance = exception;
        };
      };
      inherit flavor;
      key = "mail.clients.daily_client";
    };
  default_client = client { };
  work_client = client { profile_name = "work"; };
  catppuccin.appearance.theme.adapter = "catppuccin";
  themed_client = client { flavor = catppuccin; };
  link_paths = stated_client: entry_paths "links" stated_client.contributions;
  inherit (default_client) contributions;
  persistent_paths = contribution.values [
    "persistence"
    "directories"
  ] contributions;
  settings_errors =
    value:
    map (stated_error: stated_error.variant) (
      type.errors {
        type = adapter.settings;
        inherit value;
      }
    );
  preference_path = ".thunderbird/default/user.js";
  preference_source =
    stated_client: file_source preference_path stated_client.contributions;
  accounts_source =
    accounts:
    preference_source (client {
      inherit accounts;
    });
  identifier = address: hashString "sha256" address;
  account_key = address: "account_${identifier address}";
  submission_key = address: "smtp_${identifier address}";
  account_preferences =
    preference_set: address:
    let
      account_identifier = identifier address;
      account_prefix = "mail.account.${account_key address}";
      server_key = "mail.server.server_${account_identifier}";
      submission_prefix = "mail.smtpserver.${submission_key address}";
      identity_prefix = "mail.identity.id_${account_identifier}";
    in
    preference_set
    // {
      "${account_prefix}.identities" = "id_${account_identifier}";
      "${account_prefix}.server" = "server_${account_identifier}";
      "${server_key}.directory-rel" = "[ProfD]ImapMail/${account_identifier}";
      "${server_key}.hostname" = "imap.example.com";
      "${server_key}.login_at_startup" = true;
      "${server_key}.name" = address;
      "${server_key}.port" = 993;
      "${server_key}.socketType" = 3;
      "${server_key}.type" = "imap";
      "${server_key}.userName" = "alice";
      "${submission_prefix}.authMethod" = 3;
      "${submission_prefix}.hostname" = "smtp.example.com";
      "${submission_prefix}.port" = 465;
      "${submission_prefix}.try_ssl" = 3;
      "${submission_prefix}.username" = "alice";
      "${identity_prefix}.fullName" = "Alice";
      "${identity_prefix}.htmlSigText" = "";
      "${identity_prefix}.smtpServer" = submission_key address;
      "${identity_prefix}.useremail" = address;
      "${identity_prefix}.valid" = true;
    };
  expected_source =
    {
      addresses,
      default_address,
      theme_mode ? null,
    }:
    let
      account_keys = map account_key addresses ++ [ "account1" ];
      base_preferences = {
        "mail.accountmanager.accounts" = concatStringsSep "," account_keys;
        "mail.smtpservers" = concatStringsSep "," (map submission_key addresses);
        "mail.openpgp.allow_external_gnupg" = false;
        "mail.shell.checkDefaultClient" = false;
        "mail.accountmanager.defaultaccount" = account_key default_address;
        "mail.smtp.defaultserver" = submission_key default_address;
      };
      theme_preferences = optionalAttrs (theme_mode != null) {
        "browser.theme.content-theme" = theme_mode;
        "browser.theme.toolbar-theme" = theme_mode;
      };
      profile_preferences =
        foldl' account_preferences base_preferences addresses // theme_preferences;
      preference_line =
        name: "user_pref(\"${name}\", ${toJSON profile_preferences.${name}});\n";
      preference_text = concatMapStrings preference_line (
        attrNames profile_preferences
      );
    in
    "${writeText "user.js" "${preference_text}\n\n"}";
  double_addresses = [
    "alice@example.com"
    "alice@example.org"
  ];
  single_source = expected_source {
    addresses = [ "alice@example.com" ];
    default_address = "alice@example.com";
  };
  binding_chord = binding: binding.chord;
in
[
  {
    name = "a machine whose flavor names thunderbird assembles without errors";
    outcome = map cymenixos.error.description default_client.errors;
    expectation = [ ];
  }
  {
    name = "thunderbird places its profiles and its preferences in the home";
    outcome = entry_paths "files" contributions;
    expectation = [
      ".thunderbird/profiles.ini"
      ".thunderbird/default/user.js"
    ];
  }
  {
    name = "thunderbird installs itself";
    outcome = program_names contributions;
    expectation = [ "thunderbird" ];
  }
  {
    name = "thunderbird keeps its directory";
    outcome = persistent_paths;
    expectation = [ ".thunderbird" ];
  }
  {
    name = "thunderbird without the name of its profile misses a field";
    outcome = settings_errors { };
    expectation = [ "field_absence" ];
  }
  {
    name = "thunderbird with the name of its profile conforms";
    outcome = settings_errors { profile_name = "default"; };
    expectation = [ ];
  }
  {
    name = "thunderbird starts with the key E of the super key and shift";
    outcome = map binding_chord (
      contribution.values [ "key_bindings" ] contributions
    );
    expectation = [
      {
        modifiers = [
          "SUPER"
          "SHIFT"
        ];
        key = "E";
      }
    ];
  }
  {
    name = "the name of the profile names the directory of its preferences";
    outcome = entry_paths "files" work_client.contributions;
    expectation = [
      ".thunderbird/profiles.ini"
      ".thunderbird/work/user.js"
    ];
  }
  {
    name = "every account is an account of the account manager of thunderbird";
    outcome = accounts_source (double_accounts "private");
    expectation = expected_source {
      addresses = double_addresses;
      default_address = "alice@example.com";
    };
  }
  {
    name = "the default account is the first account of the account manager";
    outcome = {
      private = accounts_source (double_accounts "private");
      work = accounts_source (double_accounts "work");
    };
    expectation = {
      private = expected_source {
        addresses = double_addresses;
        default_address = "alice@example.com";
      };
      work = expected_source {
        addresses = double_addresses;
        default_address = "alice@example.org";
      };
    };
  }
  {
    name = "thunderbird needs no synchronization of mail";
    outcome = adapter.dependencies ? synchronization;
    expectation = false;
  }
  {
    name = "a dark theme makes the messages and the toolbar of thunderbird dark";
    outcome = preference_source themed_client;
    expectation = expected_source {
      addresses = [ "alice@example.com" ];
      default_address = "alice@example.com";
      theme_mode = 0;
    };
  }
  {
    name = "thunderbird states no mode of a theme without a theme of its user";
    outcome = preference_source default_client;
    expectation = single_source;
  }
  {
    name = "thunderbird links nothing into its profile";
    outcome = link_paths default_client;
    expectation = [ ];
  }
]

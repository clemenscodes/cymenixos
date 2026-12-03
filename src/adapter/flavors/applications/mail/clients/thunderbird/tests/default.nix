{ cymenixos, platform }:
let
  inherit (cymenixos) contribution type;
  inherit (builtins)
    filter
    hashString
    head
    isString
    length
    match
    readFile
    split
    ;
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
  theme_preferences =
    stated_client:
    let
      content = "user_pref[(]\"browser.theme.content-theme\", ([0-9])[)];";
      toolbar = "user_pref[(]\"browser.theme.toolbar-theme\", ([0-9])[)];";
    in
    match ".*${content}\n${toolbar}.*" (
      readFile (file_source preference_path stated_client.contributions)
    );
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
  preference_value =
    name: accounts:
    match ".*user_pref[(]\"${name}\", \"([^\"]*)\"[)];.*" (
      readFile (
        file_source preference_path (client { inherit accounts; }).contributions
      )
    );
  account_count =
    accounts:
    let
      account_list = head (preference_value "mail.accountmanager.accounts" accounts);
    in
    length (filter isString (split "," account_list));
  first_account = preference_value "mail.accountmanager.defaultaccount";
  default_key = address: [ "account_${hashString "sha256" address}" ];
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
    outcome = account_count (double_accounts "private");
    expectation = 3;
  }
  {
    name = "the default account is the first account of the account manager";
    outcome = {
      private = first_account (double_accounts "private");
      work = first_account (double_accounts "work");
    };
    expectation = {
      private = default_key "alice@example.com";
      work = default_key "alice@example.org";
    };
  }
  {
    name = "thunderbird needs no synchronization of mail";
    outcome = adapter.dependencies ? synchronization;
    expectation = false;
  }
  {
    name = "a dark theme makes the messages and the toolbar of thunderbird dark";
    outcome = theme_preferences themed_client;
    expectation = [
      "0"
      "0"
    ];
  }
  {
    name = "thunderbird states no mode of a theme without a theme of its user";
    outcome = theme_preferences default_client;
    expectation = null;
  }
  {
    name = "thunderbird links nothing into its profile";
    outcome = link_paths default_client;
    expectation = [ ];
  }
]

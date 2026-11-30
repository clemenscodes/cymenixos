{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    foldl'
    hashString
    readFile
    replaceStrings
    toJSON
    ;
  inherit (packages)
    lib
    thunderbird
    writeText
    ;
  inherit (lib) concatMapStrings optionalAttrs;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.mail) clients;
  inherit (ports.flavors.session) desktop;
  theme_modes = {
    dark_mode = 0;
    light_mode = 1;
  };
  identifier = account: hashString "sha256" account.address;
  account_key = account: "account_${identifier account}";
  submission_key = account: "smtp_${identifier account}";
  account_preferences =
    account:
    let
      account_identifier = identifier account;
      account_prefix = "mail.account.${account_key account}";
      server_key = "mail.server.server_${account_identifier}";
      submission_prefix = "mail.smtpserver.${submission_key account}";
      identity_prefix = "mail.identity.id_${account_identifier}";
      inherit (account.servers) retrieval submission;
    in
    {
      "${account_prefix}.identities" = "id_${account_identifier}";
      "${account_prefix}.server" = "server_${account_identifier}";
      "${server_key}.directory-rel" = "[ProfD]ImapMail/${account_identifier}";
      "${server_key}.hostname" = retrieval.host;
      "${server_key}.login_at_startup" = true;
      "${server_key}.name" = account.address;
      "${server_key}.port" = retrieval.port;
      "${server_key}.socketType" = 3;
      "${server_key}.type" = "imap";
      "${server_key}.userName" = account.login.name;
      "${submission_prefix}.authMethod" = 3;
      "${submission_prefix}.hostname" = submission.host;
      "${submission_prefix}.port" = submission.port;
      "${submission_prefix}.try_ssl" = 3;
      "${submission_prefix}.username" = account.login.name;
      "${identity_prefix}.fullName" = account.display_name;
      "${identity_prefix}.htmlSigText" = "";
      "${identity_prefix}.smtpServer" = submission_key account;
      "${identity_prefix}.useremail" = account.address;
      "${identity_prefix}.valid" = true;
    };
  default_preferences = account: {
    "mail.accountmanager.defaultaccount" = account_key account;
    "mail.smtp.defaultserver" = submission_key account;
  };
  merged_preferences =
    preference_set: account: preference_set // account_preferences account;
  profile_template = readFile ./foreign_code/profiles.ini;
in
adapter {
  port = clients;
  name = "thunderbird";
  receivers = [
    desktop
    preferences
  ];
  settings = structure "thunderbird" {
    package = field type.derivation { default = thunderbird; };
    profile_name = field type.text { };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (dependencies.accounts) entries;
      inherit (dependencies.accounts.settings) default_account;
      inherit (settings) package profile_name;
      accounts = attrValues entries;
      account_keys = map account_key accounts ++ [ "account1" ];
      submission_keys = map submission_key accounts;
      base_preferences = {
        "mail.accountmanager.accounts" = concatStringsSep "," account_keys;
        "mail.smtpservers" = concatStringsSep "," submission_keys;
        "mail.openpgp.allow_external_gnupg" = false;
        "mail.shell.checkDefaultClient" = false;
      };
      account_set = foldl' merged_preferences base_preferences accounts;
      default_set = default_preferences entries.${default_account};
      theme = core.concern.binding {
        interface = dependencies.theme;
        exception = node.appearance.theme;
      };
      theme_errors = core.concern.errors {
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
        key = ports.flavors.appearance.theme.key;
      };
      theme_set = optionalAttrs (theme != null) {
        "browser.theme.content-theme" = theme_modes.${theme.mode};
        "browser.theme.toolbar-theme" = theme_modes.${theme.mode};
      };
      profile_preferences = account_set // default_set // theme_set;
      preference_line =
        name:
        let
          value = toJSON profile_preferences.${name};
        in
        "user_pref(\"${name}\", ${value});\n";
      preference_names = attrNames profile_preferences;
      preference_text = concatMapStrings preference_line preference_names;
      preference_file = writeText "user.js" "${preference_text}\n\n";
      profile_text =
        replaceStrings [ "@profile_name@" ] [ profile_name ]
          profile_template;
      profile_list = writeText "profiles.ini" profile_text;
      binding = {
        chord = {
          modifiers = [
            "SUPER"
            "SHIFT"
          ];
          key = "E";
        };
        command = "${package}/bin/thunderbird";
      };
      home = {
        programs = [ package ];
        files = [
          {
            path = ".thunderbird/profiles.ini";
            source = "${profile_list}";
          }
          {
            path = ".thunderbird/${profile_name}/user.js";
            source = "${preference_file}";
          }
        ];
        persistence.directories = [ ".thunderbird" ];
      };
    in
    {
      errors = theme_errors;
      contributions = [
        (contribution desktop { key_bindings = [ binding ]; })
        (contribution preferences home)
      ];
    };
}

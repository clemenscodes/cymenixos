{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    attrNames
    attrValues
    concatStringsSep
    div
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
  inherit (lib) concatMapStrings optional optionalAttrs;
  inherit (structure) field option_field;
  inherit (cymenixos.desktop.structures) chord;
  inherit (ports.flavors.applications.mail) clients;
  theme_modes = {
    dark_mode = 0;
    light_mode = 1;
  };
  socket_types = {
    implicit_tls = 3;
    starttls = 2;
  };
  local_folders_key = "account1";
  chords = structure "thunderbird chords" {
    launching = option_field chord;
  };
  checks = structure "thunderbird checks" {
    default_client = field type.boolean { default = true; };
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
      "${server_key}.socketType" = socket_types.${retrieval.encryption};
      "${server_key}.type" = "imap";
      "${server_key}.userName" = account.login.name;
      "${submission_prefix}.authMethod" = 3;
      "${submission_prefix}.hostname" = submission.host;
      "${submission_prefix}.port" = submission.port;
      "${submission_prefix}.try_ssl" = socket_types.${submission.encryption};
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
  pixels = points: div (points * 8 + 3) 6;
  font_concern =
    node: interface: use:
    cymenixos.concern {
      port = ports.flavors.appearance.fonts.${use};
      inherit interface;
      exception = node.appearance.fonts.${use};
      path = [
        "appearance"
        "fonts"
        use
      ];
    };
  text_preferences = font: {
    "font.default.x-western" = "sans-serif";
    "font.name.sans-serif.x-western" = font.family;
    "font.size.variable.x-western" = pixels font.size;
  };
  monospace_preferences = font: {
    "font.name.monospace.x-western" = font.family;
    "font.size.monospace.x-western" = pixels font.size;
  };
  region_preferences = region: {
    "intl.locale.requested" = region.language.tag;
    "intl.regional_prefs.use_os_locales" = true;
  };
  optional_preferences =
    preferences: value: optionalAttrs (value != null) (preferences value);
  merged_preferences =
    preference_set: account: preference_set // account_preferences account;
  profile_template = readFile ./foreign_code/profiles.ini;
  command = "thunderbird";
in
adapter {
  port = clients;
  name = "thunderbird";
  realizations = [
    "applications"
    "home"
  ];
  kernel_interfaces = [ "linux" ];
  dependencies.fonts = {
    text = type.option (type.adapter ports.flavors.appearance.fonts.text);
    monospace = type.option (type.adapter ports.flavors.appearance.fonts.monospace);
  };
  settings = structure "thunderbird" {
    package = field type.derivation { default = thunderbird; };
    profile_name = field type.text { };
    chords = field chords { default = { }; };
    checks = field checks { default = { }; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      entries,
      ...
    }:
    let
      mail_entries = dependencies.accounts.entries;
      inherit (dependencies.accounts.settings) default_account;
      inherit (settings) package profile_name;
      accounts = attrValues mail_entries;
      account_keys = map account_key accounts ++ [ local_folders_key ];
      submission_keys = map submission_key accounts;
      base_preferences = {
        "mail.accountmanager.accounts" = concatStringsSep "," account_keys;
        "mail.smtpservers" = concatStringsSep "," submission_keys;
        "mail.openpgp.allow_external_gnupg" = false;
        "mail.shell.checkDefaultClient" = settings.checks.default_client;
      };
      account_set = foldl' merged_preferences base_preferences accounts;
      default_set = default_preferences mail_entries.${default_account};
      theme_concern = cymenixos.concern {
        port = ports.flavors.appearance.theme;
        interface = dependencies.theme;
        exception = node.appearance.theme;
        path = [
          "appearance"
          "theme"
        ];
      };
      theme = theme_concern.value;
      theme_set = optionalAttrs (theme != null) {
        "browser.theme.content-theme" = theme_modes.${theme.mode};
        "browser.theme.toolbar-theme" = theme_modes.${theme.mode};
      };
      text_concern = font_concern node dependencies.fonts.text "text";
      monospace_concern = font_concern node dependencies.fonts.monospace "monospace";
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = node.region;
        path = [ "region" ];
      };
      font_set =
        optional_preferences text_preferences text_concern.value
        // optional_preferences monospace_preferences monospace_concern.value;
      region_set = optional_preferences region_preferences region_concern.value;
      profile_preferences =
        account_set // default_set // theme_set // font_set // region_set;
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
      launch_chord = settings.chords.launching;
      binding = {
        chord = launch_chord;
        command = "${package}/bin/thunderbird";
      };
      bindings = optional (launch_chord != null) binding;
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
      errors =
        theme_concern.errors
        ++ text_concern.errors
        ++ monospace_concern.errors
        ++ region_concern.errors;
      interface = {
        application = {
          inherit command;
          media_types = [
            "x-scheme-handler/mailto"
            "message/rfc822"
          ];
        };
        default_selection = node.default_client == entries.adapter;
        key_bindings = bindings;
      };
      interface.realization = {
        applications = {
          inherit command;
          desktop_entry = "thunderbird.desktop";
        };
        home = [ home ];
      };
    };
}

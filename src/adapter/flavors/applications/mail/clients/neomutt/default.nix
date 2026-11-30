{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins)
    attrValues
    concatStringsSep
    elemAt
    genList
    length
    readFile
    replaceStrings
    toString
    ;
  inherit (packages)
    abook
    gnupg
    lib
    lynx
    mpv
    neomutt
    util-linux
    writeText
    zathura
    ;
  inherit (lib)
    defaultTo
    optional
    optionalString
    removeSuffix
    ;
  inherit (core.module_system)
    adapter
    contribution
    structure
    type
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (ports.flavors.applications) terminal;
  inherit (ports.flavors.applications.mail) clients synchronization;
  inherit (ports.flavors.session) desktop;
  mailcap_placeholders = [
    "@zathura@"
    "@lynx@"
    "@setsid@"
    "@mpv@"
    "@gpg@"
  ];
  mailcap_programs = [
    "${zathura}/bin/zathura"
    "${lynx}/bin/lynx"
    "${util-linux}/bin/setsid"
    "${mpv}/bin/mpv"
    "${gnupg}/bin/gpg"
  ];
  mailcap_template = readFile ./foreign_code/mailcap;
  mailcap_text =
    replaceStrings mailcap_placeholders mailcap_programs
      mailcap_template;
  mailcap = writeText "mailcap" mailcap_text;
  account_placeholders = [
    "@index@"
    "@address@"
    "@real_name@"
    "@account_directory@"
    "@account_file@"
    "@mailbox_directory@"
    "@submission_program@"
  ];
  configuration_placeholders = [
    "@inbox_macros@"
    "@account_registrations@"
    "@primary_account_file@"
    "@abook@"
  ];
  theme_template = readFile ./foreign_code/theme.neomuttrc;
  theme_configuration =
    palette:
    let
      theme_text = core.appearance.palette_text palette theme_template;
    in
    writeText "neomutt-theme" theme_text;
  theme_path = ".config/neomutt/theme";
  theme_entry = theme: {
    path = theme_path;
    source = "${theme_configuration theme.palette}";
  };
  account_file = account: ".config/neomutt/${account.address}";
  mail_binding = terminal_command: {
    chord = {
      modifiers = [ "SUPER" ];
      key = "E";
    };
    command = "${terminal_command} neomutt";
  };
in
adapter {
  port = clients;
  name = "neomutt";
  receivers = [
    desktop
    preferences
  ];
  dependencies = {
    synchronization = type.adapter synchronization;
    terminal = type.option (type.adapter terminal);
  };
  settings = structure "neomutt" {
    package = field type.derivation { default = neomutt; };
    terminal_command = field (type.option type.text) { default = null; };
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      inherit (dependencies.synchronization)
        mailbox_directory
        submission_program
        ;
      inherit (dependencies.accounts) entries;
      inherit (dependencies.accounts.settings) default_account;
      accounts = attrValues entries;
      account_count = length accounts;
      primary_account = entries.${default_account};
      terminal_program = dependencies.terminal.command or null;
      terminal_command = defaultTo terminal_program settings.terminal_command;
      mail_bindings = optional (terminal_command != null) (
        mail_binding terminal_command
      );
      account_text =
        template: index: account:
        replaceStrings account_placeholders [
          (toString (index + 1))
          account.address
          account.display_name
          "${mailbox_directory}/${account.address}"
          (account_file account)
          mailbox_directory
          submission_program
        ] (readFile template);
      indexed_text =
        template: index: account_text template index (elemAt accounts index);
      account_texts = template: genList (indexed_text template) account_count;
      macro_texts = account_texts ./foreign_code/inbox_macro.neomuttrc;
      inbox_macros = map (removeSuffix "\n") macro_texts;
      registrations = account_texts ./foreign_code/registration.neomuttrc;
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
      theme_presence = theme != null;
      theme_entries = optional theme_presence (theme_entry theme);
      theme_line = "\nsource $HOME/${theme_path}\n";
      theme_source = optionalString theme_presence theme_line;
      template_text = replaceStrings configuration_placeholders [
        (concatStringsSep "\n" inbox_macros)
        (concatStringsSep "\n" registrations)
        "$HOME/${account_file primary_account}"
        "${abook}"
      ] (readFile ./foreign_code/neomuttrc);
      configuration_text = template_text + theme_source;
      configuration = writeText "neomuttrc" configuration_text;
      account_configuration =
        account:
        writeText "neomutt-${account.address}" (
          account_text ./foreign_code/account.neomuttrc 0 account
        );
      account_entry = account: {
        path = account_file account;
        source = "${account_configuration account}";
      };
      account_entries = map account_entry accounts;
      home = {
        programs = [
          settings.package
          abook
          lynx
        ];
        files = [
          {
            path = ".config/neomutt/neomuttrc";
            source = "${configuration}";
          }
          {
            path = ".config/neomutt/mailcap";
            source = "${mailcap}";
          }
        ]
        ++ account_entries
        ++ theme_entries;
      };
    in
    {
      errors = theme_errors;
      contributions = [
        (contribution desktop { key_bindings = mail_bindings; })
        (contribution preferences home)
      ];
    };
}

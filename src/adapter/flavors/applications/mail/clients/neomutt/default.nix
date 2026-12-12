{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
    contribution
    error
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    all
    attrNames
    attrValues
    concatStringsSep
    elemAt
    filter
    genList
    length
    readFile
    replaceStrings
    toString
    ;
  inherit (packages)
    abook
    file
    gnupg
    lib
    lynx
    neomutt
    util-linux
    writeText
    ;
  inherit (lib)
    defaultTo
    hasInfix
    optional
    optionalString
    optionals
    removeSuffix
    splitString
    ;
  inherit (structure) field;
  inherit (ports) preferences;
  inherit (cymenixos.selection) default_interface;
  inherit (ports.flavors.applications) documents media terminal;
  inherit (ports.flavors.applications.mail) clients synchronization;
  inherit (ports.flavors.session) desktop;
  default_command =
    interfaces: (default_interface interfaces).application.command or null;
  synchronizer_absence = error.mismatch.type {
    path = [ "synchronizers" ];
    expectation = "one synchronizer of mail or a default synchronizer";
    finding = "none";
  };
  tool_placeholders = [
    "@lynx@"
    "@setsid@"
    "@gpg@"
  ];
  tool_programs = [
    "${lynx}/bin/lynx"
    "${util-linux}/bin/setsid"
    "${gnupg}/bin/gpg"
  ];
  mailcap_lines = splitString "\n" (readFile ./foreign_code/mailcap);
  mailcap =
    role_commands:
    let
      role_placeholders = attrNames role_commands;
      command_presence = placeholder: role_commands.${placeholder} != null;
      command_absence = placeholder: !(command_presence placeholder);
      present_placeholders = filter command_presence role_placeholders;
      absent_placeholders = filter command_absence role_placeholders;
      placeholder_absence = line: placeholder: !(hasInfix placeholder line);
      line_presence = line: all (placeholder_absence line) absent_placeholders;
      lines = filter line_presence mailcap_lines;
      role_command = placeholder: role_commands.${placeholder};
      role_programs = map role_command present_placeholders;
      placeholders = tool_placeholders ++ present_placeholders;
      programs = tool_programs ++ role_programs;
      mailcap_text = replaceStrings placeholders programs (
        concatStringsSep "\n" lines
      );
    in
    writeText "mailcap" mailcap_text;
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
    "@file@"
  ];
  theme_template = readFile ./foreign_code/theme.neomuttrc;
  theme_configuration =
    palette:
    let
      theme_text = cymenixos.appearance.palette_text palette theme_template;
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
    synchronizers = type.map (type.adapter synchronization);
    terminals = type.map (type.adapter terminal);
    documents.viewers = type.map (type.adapter documents.viewer);
    media.players = type.map (type.adapter media.player);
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
      synchronizer = default_interface dependencies.synchronizers;
      synchronizer_presence = synchronizer != null;
      inherit (synchronizer) mailbox_directory submission_program;
      inherit (dependencies.accounts) entries;
      inherit (dependencies.accounts.settings) default_account;
      accounts = attrValues entries;
      account_count = length accounts;
      primary_account = entries.${default_account};
      terminal_program = default_command dependencies.terminals;
      document_viewers = dependencies.documents.viewers;
      media_players = dependencies.media.players;
      role_commands = {
        "@document_viewer@" = default_command document_viewers;
        "@media_player@" = default_command media_players;
      };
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
      theme_presence = theme != null;
      theme_entries = optional theme_presence (theme_entry theme);
      theme_line = "\nsource $HOME/${theme_path}\n";
      theme_source = optionalString theme_presence theme_line;
      template_text = replaceStrings configuration_placeholders [
        (concatStringsSep "\n" inbox_macros)
        (concatStringsSep "\n" registrations)
        "$HOME/${account_file primary_account}"
        "${abook}"
        "${file}/bin/file"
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
            source = "${mailcap role_commands}";
          }
        ]
        ++ account_entries
        ++ theme_entries;
      };
    in
    {
      errors =
        theme_concern.errors ++ optional (!synchronizer_presence) synchronizer_absence;
      contributions = optionals synchronizer_presence [
        (contribution desktop { key_bindings = mail_bindings; })
        (contribution preferences home)
      ];
    };
}

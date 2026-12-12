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
    xdg-utils
    writeText
    ;
  inherit (lib)
    concatMapStrings
    defaultTo
    hasInfix
    optional
    optionalString
    optionals
    removeSuffix
    splitString
    ;
  inherit (structure) field option_field;
  inherit (cymenixos.desktop.structures) chord;
  inherit (cymenixos.process.structures) duration;
  inherit (ports) preferences;
  inherit (cymenixos.selection) default_interface;
  inherit (cymenixos.region) time_pattern;
  inherit (ports.flavors.applications)
    documents
    images
    media
    terminal
    ;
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
    "@xdg_open@"
  ];
  tool_programs = [
    "${lynx}/bin/lynx"
    "${util-linux}/bin/setsid"
    "${gnupg}/bin/gpg"
    "${xdg-utils}/bin/xdg-open"
  ];
  region_date_lines =
    region:
    let
      inherit (region) clock;
      date = defaultTo "%x" clock.patterns.date;
      time = defaultTo "%X" (time_pattern clock);
    in
    [
      "set date_format=\"${date} ${time}\""
      "set locale=\"${region.formats.time}\""
    ];
  date_lines =
    date_format: region:
    if date_format != null then
      [ "set date_format=\"${date_format}\"" ]
    else if region != null then
      region_date_lines region
    else
      [ ];
  line_ending = line: "${line}\n";
  line_text = concatMapStrings line_ending;
  application =
    terminal_command:
    let
      command_prefix = optionalString (
        terminal_command != null
      ) "${terminal_command} ";
    in
    {
      command = "${command_prefix}neomutt";
      desktop_entry = null;
      media_types = [ ];
    };
  mailcap_lines = splitString "\n" (readFile ./foreign_code/mailcap);
  mailcap =
    role_commands: lynx_width: editor:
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
      placeholders =
        tool_placeholders
        ++ [
          "@lynx_width@"
          "@editor@"
        ]
        ++ present_placeholders;
      programs =
        tool_programs
        ++ [
          lynx_width
          editor
        ]
        ++ role_programs;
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
    "@sidebar_visibility@"
    "@sidebar_width@"
  ];
  configuration_placeholders = [
    "@inbox_macros@"
    "@account_registrations@"
    "@primary_account_file@"
    "@abook@"
    "@file@"
    "@deletion@"
    "@checking_interval@"
    "@editor@"
    "@date_settings@"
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
  mail_binding = launch_chord: terminal_command: {
    chord = launch_chord;
    command = "${terminal_command} neomutt";
  };
  lynx_width_argument =
    width: optionalString (width != null) " -width=${toString width}";
  chords = structure "neomutt chords" {
    launch = option_field chord;
  };
  html = structure "neomutt html" {
    width = option_field type.integer;
  };
  sidebar = structure "neomutt sidebar" {
    visibility = field type.boolean { default = false; };
    width = field type.integer { default = 30; };
  };
  deletion = structure "neomutt deletion" {
    confirmation = field type.boolean { default = true; };
  };
  checking = structure "neomutt checking" {
    interval = field duration { default.milliseconds = 5000; };
  };
  switch = state: if state then "yes" else "no";
  deletion_answer = confirmation: if confirmation then "ask-yes" else "yes";
  seconds = interval: toString (interval.milliseconds / 1000);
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
    images.viewers = type.map (type.adapter images.viewer);
  };
  settings = structure "neomutt" {
    package = field type.derivation { default = neomutt; };
    terminal_command = field (type.option type.text) { default = null; };
    editor_command = field (type.option type.text) { default = null; };
    date_format = field (type.option type.text) { default = null; };
    chords = field chords { default = { }; };
    html = field html { default = { }; };
    sidebar = field sidebar { default = { }; };
    deletion = field deletion { default = { }; };
    checking = field checking { default = { }; };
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
      synchronizer = default_interface dependencies.synchronizers;
      synchronizer_presence = synchronizer != null;
      inherit (synchronizer) mailbox_directory submission_program;
      mail_entries = dependencies.accounts.entries;
      inherit (dependencies.accounts.settings) default_account;
      accounts = attrValues mail_entries;
      account_count = length accounts;
      primary_account = mail_entries.${default_account};
      terminal_program = default_command dependencies.terminals;
      document_viewers = dependencies.documents.viewers;
      media_players = dependencies.media.players;
      role_commands = {
        "@document_viewer@" = default_command document_viewers;
        "@media_player@" = default_command media_players;
        "@image_viewer@" = default_command dependencies.images.viewers;
      };
      editor = defaultTo "$EDITOR" settings.editor_command;
      region_concern = cymenixos.concern {
        port = ports.flavors.region;
        interface = dependencies.region;
        exception = node.region;
        path = [ "region" ];
      };
      date_text = line_text (date_lines settings.date_format region_concern.value);
      lynx_width = lynx_width_argument settings.html.width;
      terminal_command = defaultTo terminal_program settings.terminal_command;
      launch_chord = settings.chords.launch;
      binding_presence = terminal_command != null && launch_chord != null;
      mail_bindings = optional binding_presence (
        mail_binding launch_chord terminal_command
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
          (switch settings.sidebar.visibility)
          (toString settings.sidebar.width)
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
        (deletion_answer settings.deletion.confirmation)
        (seconds settings.checking.interval)
        editor
        date_text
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
            source = "${mailcap role_commands lynx_width editor}";
          }
        ]
        ++ account_entries
        ++ theme_entries;
      };
    in
    {
      errors =
        theme_concern.errors
        ++ region_concern.errors
        ++ optional (!synchronizer_presence) synchronizer_absence;
      interface = {
        application = application terminal_command;
        default = node.default_client == entries.adapter;
      };
      contributions = optionals synchronizer_presence [
        (contribution desktop { key_bindings = mail_bindings; })
        (contribution preferences home)
      ];
    };
}

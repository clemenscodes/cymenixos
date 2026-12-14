{ cymenixos, ... }:
let
  inherit (cymenixos)
    adapter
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
    lib
    lynx
    neomutt
    util-linux
    writeText
    ;
  inherit (lib)
    concatMapStrings
    defaultTo
    hasInfix
    mapNullable
    optional
    optionalString
    optionals
    removeSuffix
    splitString
    ;
  inherit (structure) field option_field;
  inherit (cymenixos.desktop.structures) chord;
  inherit (cymenixos.process.structures) duration;
  inherit (cymenixos.selection) default_interface;
  agent_programs = agent: agent.programs;
  encryption_program = programs: programs.encryption;
  opening_program = opening: opening.program;
  inherit (cymenixos.region) time_pattern;
  inherit (ports.flavors.applications)
    documents
    images
    media
    terminal
    ;
  inherit (ports.flavors.applications.mail) clients submission synchronization;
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
  ];
  tool_programs = [
    "${lynx}/bin/lynx"
    "${util-linux}/bin/setsid"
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
    "@submission@"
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
  submission_template = readFile ./foreign_code/submission.neomuttrc;
  submission_text =
    submitter: account:
    optionalString (submitter != null) (
      replaceStrings
        [ "@submission_program@" "@address@" ]
        [ submitter.program account.address ]
        submission_template
    );
  mail_binding = launch_chord: terminal_command: {
    chord = launch_chord;
    command = "${terminal_command} neomutt";
  };
  lynx_width_argument =
    width: optionalString (width != null) " -width=${toString width}";
  chords = structure "neomutt chords" {
    launching = option_field chord;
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
  kernel_interfaces = [ "linux" ];
  realizations = [ "home" ];
  dependencies = {
    synchronizers = type.map (type.adapter synchronization);
    submitters = type.map (type.adapter submission);
    terminals = type.map (type.adapter terminal);
    documents.viewers = type.map (type.adapter documents.viewer);
    media.players = type.map (type.adapter media.player);
    images.viewers = type.map (type.adapter images.viewer);
    key_agents = type.map (type.adapter ports.flavors.applications.keys.agent);
    opening = type.option (
      type.adapter ports.flavors.applications.associations.opening
    );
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
      inherit (synchronizer) mailbox_directory;
      submitter = default_interface dependencies.submitters;
      mail_entries = dependencies.accounts.entries;
      inherit (dependencies.accounts.settings) default_account;
      accounts = attrValues mail_entries;
      account_count = length accounts;
      primary_account = mail_entries.${default_account};
      terminal_program = default_command dependencies.terminals;
      document_viewers = dependencies.documents.viewers;
      media_players = dependencies.media.players;
      key_programs = mapNullable agent_programs (
        default_interface dependencies.key_agents
      );
      role_commands = {
        "@document_viewer@" = default_command document_viewers;
        "@media_player@" = default_command media_players;
        "@image_viewer@" = default_command dependencies.images.viewers;
        "@gpg@" = mapNullable encryption_program key_programs;
        "@opener@" = mapNullable opening_program dependencies.opening;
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
      launch_chord = settings.chords.launching;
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
          (submission_text submitter account)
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
        default_selection = node.default_client == entries.adapter;
        key_bindings = optionals synchronizer_presence mail_bindings;
      };
      interface.realization = {
        home = optionals synchronizer_presence [
          home
        ];
      };
    };
}

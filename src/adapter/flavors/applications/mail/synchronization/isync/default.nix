{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    contribution
    packages
    ports
    ;
  inherit (builtins)
    attrValues
    concatStringsSep
    div
    filter
    mapAttrs
    readFile
    replaceStrings
    toJSON
    toString
    ;
  inherit (packages)
    bash
    coreutils
    goimapnotify
    isync
    lib
    libnotify
    mailcap
    msmtp
    notmuch
    openssl
    writeShellApplication
    writeText
    ;
  inherit (lib)
    escapeShellArg
    getExe
    hasPrefix
    nameValuePair
    optionalString
    optionals
    ;
  inherit (cymenixos.process) invocation;
  inherit (ports) preferences;
  inherit (ports.flavors.applications.mail) synchronization;
  password_arguments = account: [
    "${coreutils}/bin/cat"
    account.login.password_file
  ];
  password_command =
    account:
    let
      arguments = map escapeShellArg (password_arguments account);
    in
    concatStringsSep " " arguments;
  name_characters = [
    "@"
    ":"
    "\\"
    "["
    "]"
  ];
  name_replacements = [
    "-"
    "-"
    "-"
    ""
    ""
  ];
  service_name =
    account: replaceStrings name_characters name_replacements account.address;
  account_placeholders = [
    "@address@"
    "@user_name@"
    "@password_command@"
    "@retrieval_host@"
    "@retrieval_port@"
    "@retrieval_encryption@"
    "@authentication_mechanisms@"
    "@submission_host@"
    "@submission_port@"
    "@submission_starttls@"
    "@authentication@"
    "@account_directory@"
    "@message_limit@"
  ];
  synchronization_mechanisms = {
    login = "LOGIN";
    plain = "PLAIN";
  };
  submission_mechanisms = {
    login = "login";
    plain = "plain";
  };
  retrieval_encryptions = {
    implicit_tls = "IMAPS";
    starttls = "STARTTLS";
  };
  submission_starttls_switches = {
    implicit_tls = "off";
    starttls = "on";
  };
  mechanism_name =
    names: negotiation: server:
    let
      inherit (server.authentication) mechanism;
    in
    if mechanism == null then negotiation else names.${mechanism};
  message_limit = messages: if messages == null then "0" else toString messages;
  index_placeholders = [
    "@mailbox_directory@"
    "@real_name@"
    "@other_addresses@"
    "@primary_address@"
  ];
  account_address = account: account.address;
  notification_name = account: "imapnotify-${service_name account}-config.json";
  notification_text =
    notification:
    let
      inherit (notification) summary body;
      texts = filter (text: text != null) [
        summary
        body
      ];
      arguments = concatStringsSep " " (map escapeShellArg texts);
    in
    optionalString (summary != null) "notify-send ${arguments}\n";
  arrival =
    notification:
    writeShellApplication {
      name = "mail_arrival";
      runtimeInputs = [
        notmuch
        libnotify
      ];
      text = "notmuch new\n" + notification_text notification;
    };
  notification_configuration =
    push: account:
    let
      inherit (account.servers) retrieval;
      starttls = retrieval.encryption == "starttls";
    in
    writeText (notification_name account) (toJSON {
      boxes = push.folders;
      inherit (retrieval) host port;
      onNewMail = "${isync}/bin/mbsync --all";
      onNewMailPost = "${arrival push.notification}/bin/mail_arrival";
      passwordCmd = password_command account;
      tls = true;
      tlsOptions = {
        inherit starttls;
        rejectUnauthorized = true;
      };
      username = account.login.name;
    });
  notification_file = push: account: {
    path = ".config/imapnotify/${notification_name account}";
    source = "${notification_configuration push account}";
  };
  notification_service = push: account: {
    name = "imapnotify_${service_name account}";
    invocation =
      invocation "${goimapnotify}/bin/goimapnotify" [
        "--conf"
        "${notification_configuration push account}"
      ]
      // {
        environment.PATH = "${notmuch}/bin:${isync}/bin:${bash}/bin";
      };
  };
  index_path = ".config/notmuch/default/config";
  synchronization_template = readFile ./foreign_code/account.isyncrc;
  submission_template = readFile ./foreign_code/account.msmtprc;
  index_template = readFile ./foreign_code/notmuch.ini;
  configuration_file = cymenixos.generation.directory_file ".config";
in
adapter {
  port = synchronization;
  name = "isync";
  receivers = [ preferences ];
  implementation =
    {
      node,
      dependencies,
      entries,
      ...
    }:
    let
      inherit (node) mailbox_directory push;
      push_accounts = optionals (push.folders != [ ]) accounts;
      home_path = account_home entries.user;
      home_file = path: if hasPrefix "/" path then path else "${home_path}/${path}";
      home_account =
        _: account:
        account
        // {
          login = account.login // {
            password_file = home_file account.login.password_file;
          };
        };
      mail_entries = mapAttrs home_account dependencies.accounts.entries;
      inherit (dependencies.accounts.settings) default_account;
      accounts = attrValues mail_entries;
      primary_account = mail_entries.${default_account};
      secondary_presence = account: account.address != primary_account.address;
      secondary_accounts = filter secondary_presence accounts;
      seconds = div node.interval.milliseconds 1000;
      interval = toString seconds;
      account_directory = account: "${mailbox_directory}/${account.address}";
      account_text =
        template: account:
        let
          inherit (account.servers) retrieval submission;
        in
        replaceStrings account_placeholders [
          account.address
          account.login.name
          (password_command account)
          retrieval.host
          (toString retrieval.port)
          retrieval_encryptions.${retrieval.encryption}
          (mechanism_name synchronization_mechanisms "*" retrieval)
          submission.host
          (toString submission.port)
          submission_starttls_switches.${submission.encryption}
          (mechanism_name submission_mechanisms "on" submission)
          (account_directory account)
          (message_limit node.retention.messages)
        ] template;
      synchronization_text = concatStringsSep "\n\n" (
        map (account_text synchronization_template) accounts
      );
      synchronization_configuration = writeText "isyncrc" synchronization_text;
      default_line =
        account:
        optionalString (
          account.address == primary_account.address
        ) "account default : ${account.address}";
      submission_text =
        account:
        let
          account_lines = account_text submission_template account;
        in
        account_lines + default_line account;
      submission_configuration = writeText "msmtp-config" (
        concatStringsSep "\n" (map submission_text accounts)
      );
      secondary_addresses = map account_address secondary_accounts;
      index_text = replaceStrings index_placeholders [
        mailbox_directory
        primary_account.display_name
        (concatStringsSep ";" secondary_addresses)
        primary_account.address
      ] index_template;
      index_file = writeText "notmuch-config" index_text;
      error_report = "error: mail_synchronization: mbsync failed, retry in ${interval}s";
      synchronization_program = writeShellApplication {
        name = "mail_synchronization";
        runtimeInputs = [
          isync
          coreutils
        ];
        text = ''
          while true; do
            if ! mbsync --all --verbose --config "$HOME/.config/isyncrc"; then
              echo "${error_report}" >&2
            fi
            sleep ${interval}
          done
        '';
      };
      synchronization_path = getExe synchronization_program;
      account_private_directory =
        account: cymenixos.linux.private_directory (account_directory account);
      synchronization_service = {
        name = "mail_synchronization";
        invocation = invocation synchronization_path [ ];
      };
      home = {
        programs = [
          isync
          msmtp
          notmuch
          openssl
          mailcap
        ];
        directories = [
          { path = mailbox_directory; }
        ]
        ++ map account_private_directory accounts;
        files = [
          (configuration_file "isyncrc" "${synchronization_configuration}")
          (configuration_file "msmtp/config" "${submission_configuration}")
          {
            path = index_path;
            source = "${index_file}";
          }
        ]
        ++ map (notification_file push) push_accounts;
        session = {
          variables = [
            (nameValuePair "MSMTPQ_Q" "${home_path}/.local/share/msmtp/queue")
            (nameValuePair "MSMTPQ_LOG" "${home_path}/.local/share/msmtp/queue.log")
            (nameValuePair "NOTMUCH_CONFIG" "${home_path}/${index_path}")
            (nameValuePair "NMBGIT" "${home_path}/.local/share/notmuch/nmbug")
          ];
          services.login = [
            synchronization_service
          ]
          ++ map (notification_service push) push_accounts;
        };
        persistence.directories = [ mailbox_directory ];
      };
    in
    {
      interface = {
        default = node.default_synchronizer == entries.adapter;
        inherit mailbox_directory;
        submission_program = "${msmtp}/bin/msmtp";
      };
      contributions = [ (contribution preferences home) ];
    };
}

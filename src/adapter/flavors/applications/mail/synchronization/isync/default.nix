{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    packages
    ports
    type
    ;
  inherit (builtins)
    attrValues
    concatLists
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
    mailcap
    notmuch
    openssl
    writeShellApplication
    writeText
    ;
  inherit (lib)
    escapeShellArg
    getExe
    mapAttrsToList
    nameValuePair
    optionalString
    optionals
    ;
  inherit (cymenixos.process) invocation;
  inherit (ports.flavors.applications.mail) synchronization;
  inherit (ports.flavors.session.desktop) notifications;
  password_arguments = account: [
    "${coreutils}/bin/cat"
    account.password_path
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
    "@account_directory@"
    "@message_limit@"
  ];
  mechanism_names = {
    login = "LOGIN";
    plain = "PLAIN";
  };
  retrieval_encryptions = {
    implicit_tls = "IMAPS";
    starttls = "STARTTLS";
  };
  mechanism_name =
    server:
    let
      inherit (server.authentication) mechanism;
    in
    if mechanism == null then "*" else mechanism_names.${mechanism};
  message_limit = messages: if messages == null then "0" else toString messages;
  index_placeholders = [
    "@mailbox_directory@"
    "@real_name@"
    "@secondary_addresses@"
    "@primary_address@"
  ];
  account_address = account: account.address;
  notification_name = account: "imapnotify-${service_name account}-config.json";
  notification_text =
    notification:
    let
      inherit (notification) summary body sender;
      texts = filter (text: text != null) [
        summary
        body
      ];
      arguments = concatStringsSep " " (map escapeShellArg texts);
    in
    optionalString (summary != null && sender != null) "${sender} ${arguments}\n";
  arrival =
    notification:
    writeShellApplication {
      name = "mail_arrival";
      runtimeInputs = [ notmuch ];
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
  index_template = readFile ./foreign_code/notmuch.ini;
  configuration_file = cymenixos.generation.directory_file ".config";
in
adapter {
  port = synchronization;
  name = "isync";
  realizations = [ "home" ];
  kernel_interfaces = [ "linux" ];
  dependencies.notifications = type.option (type.adapter notifications);
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  implementation =
    {
      node,
      dependencies,
      entries,
      ...
    }:
    let
      mailbox_directory =
        if node.mailbox_directory == null then
          ".local/share/mail"
        else
          node.mailbox_directory;
      sender =
        if dependencies.notifications == null then
          null
        else
          dependencies.notifications.sender;
      notification = node.push.notification // {
        inherit sender;
      };
      push = node.push // {
        inherit notification;
      };
      push_accounts = optionals (push.folders != [ ]) accounts;
      announcement_presence =
        sender == null && push_accounts != [ ] && notification.summary != null;
      announcement =
        if announcement_presence then
          { inherit (notification) summary body; }
        else
          null;
      home_path = account_home entries.user;
      password_secret =
        name: account:
        cymenixos.secrets.reading {
          publications = dependencies.secrets;
          path = [
            "accounts"
            name
            "login"
            "password"
          ];
          name = "mail/${name}/password";
          source = account.login.password;
          owner = entries.user;
        };
      home_account =
        name: account:
        account // { password_path = (password_secret name account).path; };
      mail_entries = mapAttrs home_account dependencies.accounts.entries;
      password_errors = concatLists (
        mapAttrsToList (
          name: account: (password_secret name account).errors
        ) dependencies.accounts.entries
      );
      password_secrets = mapAttrsToList (
        name: account: (password_secret name account).offer
      ) dependencies.accounts.entries;
      inherit (dependencies.accounts.settings) default_account;
      accounts = attrValues mail_entries;
      primary_account = mail_entries.${default_account};
      secondary_presence = account: account.address != primary_account.address;
      secondary_accounts = filter secondary_presence accounts;
      seconds = div node.interval.milliseconds 1000;
      interval = toString seconds;
      account_directory = account: "${mailbox_directory}/${account.address}";
      account_text =
        account:
        let
          inherit (account.servers) retrieval;
        in
        replaceStrings account_placeholders [
          account.address
          account.login.name
          (password_command account)
          retrieval.host
          (toString retrieval.port)
          retrieval_encryptions.${retrieval.encryption}
          (mechanism_name retrieval)
          (account_directory account)
          (message_limit node.retention.messages)
        ] synchronization_template;
      synchronization_text = concatStringsSep "\n\n" (map account_text accounts);
      synchronization_configuration = writeText "isyncrc" synchronization_text;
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
        secrets = password_secrets;
        programs = [
          isync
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
          {
            path = index_path;
            source = "${index_file}";
          }
        ]
        ++ map (notification_file push) push_accounts;
        session = {
          variables = [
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
      errors = password_errors;
      interface = {
        default_selection = node.default_synchronizer == entries.adapter;
        inherit mailbox_directory announcement;
      };
      interface.realization.home = [ home ];
    };
}

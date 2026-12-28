{ cymenixos, ... }:
let
  inherit (cymenixos)
    account_home
    adapter
    packages
    ports
    structure
    type
    ;
  inherit (builtins)
    attrValues
    concatLists
    mapAttrs
    concatStringsSep
    readFile
    replaceStrings
    toString
    ;
  inherit (packages)
    coreutils
    lib
    writeText
    ;
  inherit (lib)
    escapeShellArg
    mapAttrsToList
    nameValuePair
    optionalString
    ;
  inherit (structure) field;
  inherit (ports.flavors.applications.mail) submission;
  account_placeholders = [
    "@address@"
    "@user_name@"
    "@password_command@"
    "@submission_host@"
    "@submission_port@"
    "@submission_starttls@"
    "@authentication@"
  ];
  mechanism_names = {
    login = "login";
    plain = "plain";
  };
  starttls_switches = {
    implicit_tls = "off";
    starttls = "on";
  };
  mechanism_name =
    server:
    let
      inherit (server.authentication) mechanism;
    in
    if mechanism == null then "on" else mechanism_names.${mechanism};
  account_template = readFile ./foreign_code/account.msmtprc;
  configuration_file = cymenixos.generation.directory_file ".config";
in
adapter {
  port = submission;
  name = "msmtp";
  realizations = [ "home" ];
  dependencies.secrets = type.required_map (
    type.adapter ports.flavors.security.secrets
  );
  kernel_interfaces = [ "linux" ];
  settings = structure "msmtp" {
    package = field type.derivation { default = packages.msmtp; };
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
      msmtp = settings.package;
      home_path = account_home entries.user;
      queue_path = "${home_path}/.local/share/msmtp";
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
      password_account =
        name: account:
        account // { password_path = (password_secret name account).path; };
      mail_entries = mapAttrs password_account dependencies.accounts.entries;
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
      password_command =
        account: "${coreutils}/bin/cat ${escapeShellArg account.password_path}";
      account_text =
        account:
        let
          server = account.servers.submission;
        in
        replaceStrings account_placeholders [
          account.address
          account.login.name
          (password_command account)
          server.host
          (toString server.port)
          starttls_switches.${server.encryption}
          (mechanism_name server)
        ] account_template;
      default_line =
        account:
        optionalString (
          account.address == primary_account.address
        ) "account default : ${account.address}";
      submission_text = account: account_text account + default_line account;
      configuration = writeText "msmtp-config" (
        concatStringsSep "\n" (map submission_text accounts)
      );
    in
    {
      errors = password_errors;
      interface = {
        default_selection = node.default_submitter == entries.adapter;
        program = "${msmtp}/bin/msmtp";
      };
      interface.realization = {
        home = [
          {
            programs = [ msmtp ];
            secrets = password_secrets;
            files = [ (configuration_file "msmtp/config" "${configuration}") ];
            session.variables = [
              (nameValuePair "MSMTPQ_Q" "${queue_path}/queue")
              (nameValuePair "MSMTPQ_LOG" "${queue_path}/queue.log")
            ];
          }
        ];
      };
    };
}

{ cymenixos, ... }:
let
  inherit (builtins)
    attrNames
    concatMap
    concatStringsSep
    filter
    hasAttr
    head
    listToAttrs
    stringLength
    substring
    ;
  inherit (cymenixos)
    account_home
    adapter
    error
    machine_home
    packages
    ports
    structure
    type
    ;
  inherit (packages) lib util-linux;
  inherit (lib) unique;
  inherit (cymenixos.process) invocation;
  inherit (cymenixos.linux.structures) channels;
  inherit (ports.flavors.session) shell;
  root_login = {
    shell = null;
    identifier = null;
  };
  password = structure "account database password" {
    password = structure.field (type.option cymenixos.secrets.structures.secret) {
      default = null;
    };
  };
  secret_name = name: "accounts/${name}/password";
  password_value = passwords: name: passwords.${name}.password or null;
  program_path = package: "/usr/bin/${package.meta.mainProgram}";
  shell_path =
    default_shell: login:
    if login.shell == null then default_shell else program_path login.shell;
  record = password_file: default_shell: name: login: {
    inherit name;
    inherit password_file;
    groups = [ ];
    shell = shell_path default_shell login;
    home = account_home name;
    identifier = if name == "root" then 0 else login.identifier;
  };
  shell_presence = login: login.shell != null;
  login_shell = login: login.shell;
  setpriv = "${util-linux}/bin/setpriv";
  home_invocation =
    name:
    invocation setpriv [
      "--reuid"
      name
      "--regid"
      name
      "--init-groups"
      "--reset-env"
      "${packages.cymenixos}/bin/cymenixos"
      "home"
      "activate"
      (machine_home name)
    ];
in
adapter {
  port = ports.system.users;
  name = "account_database";
  kernel_interfaces = [ "linux" ];
  settings = structure "account_database" {
    accounts = structure.field (type.map password) { default = { }; };
  };
  realizations = [
    "probes"
    "root"
    "secrets"
  ];
  required_realizations = [ "root" ];
  dependencies = {
    flavors = type.collection ports.flavors;
    shells = type.map (type.adapter shell);
    realizations.userland = type.realizations "userland" channels.userland;
    secrets = type.required_map (type.adapter ports.flavors.security.secrets);
  };
  implementation =
    {
      node,
      settings,
      dependencies,
      ...
    }:
    let
      logins = {
        root = root_login;
      }
      // node.accounts;
      names = attrNames logins;
      login_value = name: logins.${name};
      login_list = map login_value names;
      shell_logins = filter shell_presence login_list;
      shells = map login_shell shell_logins;
      declared_flavors = attrNames dependencies.flavors.entries;
      flavor_names = declared_flavors;
      flavor_placements =
        flavor:
        let
          prefix = "${flavor}.";
          foreign_presence = key: substring 0 (stringLength prefix) key != prefix;
          secret_keys = attrNames dependencies.secrets;
        in
        removeAttrs dependencies.secrets (filter foreign_presence secret_keys);
      password_reading =
        flavor: name:
        cymenixos.secrets.reading {
          placements = flavor_placements flavor;
          path = [
            "adapters"
            "account_database"
            "accounts"
            name
            "password"
          ];
          name = secret_name name;
          source = password_value settings.accounts name;
        };
      password_presence = name: password_value settings.accounts name != null;
      password_names = filter password_presence (attrNames node.accounts);
      flavor_readings = flavor: map (password_reading flavor) password_names;
      reading_errors = unique (
        concatMap (reading: reading.errors) (concatMap flavor_readings flavor_names)
      );
      secret_entry = flavor: {
        name = flavor;
        value = [
          { secrets = map (reading: reading.offer) (flavor_readings flavor); }
        ];
      };
      flavor_record =
        flavor: name:
        let
          role_shell = dependencies.shells."${flavor}.${name}" or null;
          flavor_presence = offer: (offer.entry_names.flavor or null) == flavor;
          flavor_userlands = filter flavor_presence dependencies.realizations.userland;
          userland =
            if flavor_userlands == [ ] then null else (head flavor_userlands).value;
          default_shell =
            if userland == null then null else userland.shell.login.default_path;
          password_file =
            if password_presence name then (password_reading flavor name).path else null;
          account_record = record password_file default_shell name (login_value name);
          role_record = account_record // {
            shell = program_path role_shell.package;
          };
        in
        if role_shell == null then account_record else role_record;
      flavor_shell_packages =
        flavor:
        let
          role_shell_package =
            name: dependencies.shells."${flavor}.${name}".package or null;
          role_packages = map role_shell_package names;
        in
        filter (package: package != null) role_packages;
      shell_absence = flavor: name: (flavor_record flavor name).shell == null;
      shell_error =
        flavor: name:
        error.mismatch.type {
          path = [
            "accounts"
            name
            "shell"
          ];
          expectation = "a shell of the account, of its role or of the userland of its flavor";
          finding = "none in the flavor ${flavor}";
        };
      flavor_shell_errors =
        flavor: map (shell_error flavor) (filter (shell_absence flavor) names);
      account_absence = name: !(hasAttr name node.accounts);
      password_error =
        name:
        error.mismatch.type {
          path = [
            "adapters"
            "account_database"
            "accounts"
            name
          ];
          expectation = "the password of an account that the users state";
          finding = "the account ${name}, which the users do not state";
        };
      password_errors = map password_error (
        filter account_absence (attrNames settings.accounts)
      );
      shell_line =
        account_record: "${account_record.name} ${toString account_record.shell}";
      shell_records =
        flavor:
        filter (account_record: account_record.shell != null) (
          map (flavor_record flavor) names
        );
      shell_lines =
        flavor: concatStringsSep "\n" (map shell_line (shell_records flavor)) + "\n";
      shell_probe =
        flavor:
        cymenixos.linux.probe {
          name = "login_shells";
          expectation = "every account has its login shell";
          text = ''
            while read -r account shell; do
              account_record=$(grep "^$account:" /etc/passwd)
              login_shell=$(cut --delimiter : --fields 7 <<< "$account_record")
              if [ "$login_shell" != "$shell" ]; then
                echo "probe: login shell of $account: $login_shell"
                exit 1
              fi
            done <<'SHELLS'
            ${shell_lines flavor}SHELLS
          '';
        };
      probe_entry = flavor: {
        name = flavor;
        value = [ { probes = [ (shell_probe flavor) ]; } ];
      };
      flavor_entry = flavor: {
        name = flavor;
        value = [
          {
            accounts = map (flavor_record flavor) names;
            programs = unique (shells ++ flavor_shell_packages flavor);
            phases.home_activation = map home_invocation (attrNames node.accounts);
          }
        ];
      };
    in
    {
      interface = {
        accounts = attrNames node.accounts;
        realization = {
          root.entries = listToAttrs (map flavor_entry flavor_names);
          secrets.entries = listToAttrs (map secret_entry flavor_names);
          probes.entries = listToAttrs (map probe_entry flavor_names);
        };
      };
      errors =
        concatMap flavor_shell_errors flavor_names ++ password_errors ++ reading_errors;
    };
}

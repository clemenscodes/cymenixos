{
  core,
  ports,
  packages,
  account_home,
  home_activation,
  ...
}:
let
  inherit (builtins) attrNames filter;
  inherit (packages) bashInteractive lib util-linux;
  inherit (lib) unique;
  inherit (core.module_system) adapter contribution type;
  inherit (core.process) program_step;
  inherit (ports.flavors.base) hierarchy;
  inherit (ports.flavors.session) shell;
  root_login = {
    password_file = null;
    shell = null;
  };
  shell_path =
    login:
    if login.shell == null then
      "${bashInteractive}/bin/bash"
    else
      "/usr/bin/${login.shell.meta.mainProgram}";
  record = name: login: {
    inherit name;
    inherit (login) password_file;
    groups = [ ];
    shell = shell_path login;
    home = account_home name;
    identifier = if name == "root" then 0 else null;
  };
  shell_presence = login: login.shell != null;
  login_shell = login: login.shell;
  setpriv = "${util-linux}/bin/setpriv";
  home_step =
    name:
    program_step "home_${name}" setpriv
      [
        "--reuid"
        name
        "--regid"
        name
        "--init-groups"
        "--reset-env"
        (home_activation name)
      ]
      [ "activation" ];
in
adapter {
  port = ports.system.users;
  name = "account_database";
  receivers = [ hierarchy ];
  dependencies = {
    flavors = type.collection ports.flavors;
    shells = type.map (type.adapter shell);
  };
  implementation =
    { node, dependencies, ... }:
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
      flavor_names = attrNames dependencies.flavors.entries;
      flavor_record =
        flavor: name:
        let
          role_shell = dependencies.shells."${flavor}.${name}" or null;
          account_record = record name (login_value name);
          role_record = account_record // {
            shell = role_shell.program;
          };
        in
        if role_shell == null then account_record else role_record;
      flavor_address = flavor: { ${ports.flavors.entry} = flavor; };
      flavor_contribution =
        flavor:
        contribution.addressed_contribution hierarchy (flavor_address flavor) {
          accounts = map (flavor_record flavor) names;
          programs = unique shells;
          steps.transition = map home_step (attrNames node.accounts);
        };
    in
    {
      contributions = map flavor_contribution flavor_names;
    };
}

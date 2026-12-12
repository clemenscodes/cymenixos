{ cymenixos, ... }:
let
  inherit (builtins) attrNames filter hasAttr;
  inherit (cymenixos)
    account_home
    adapter
    contribution
    machine_home
    packages
    ports
    type
    ;
  inherit (packages) lib util-linux;
  inherit (lib) unique;
  inherit (cymenixos.process) program_step;
  inherit (ports.flavors.base) hierarchy userland;
  inherit (ports.flavors.session) shell;
  root_login = {
    password_file = null;
    shell = null;
    identifier = null;
  };
  shell_path =
    default_shell: login:
    if login.shell == null then
      default_shell
    else
      "/usr/bin/${login.shell.meta.mainProgram}";
  record = default_shell: name: login: {
    inherit name;
    inherit (login) password_file;
    groups = [ ];
    shell = shell_path default_shell login;
    home = account_home name;
    identifier = if name == "root" then 0 else login.identifier;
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
        "${packages.cymenixos}/bin/cymenixos"
        "home"
        "activate"
        (machine_home name)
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
    userlands = type.map (type.adapter userland);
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
      userland_presence = flavor: hasAttr flavor dependencies.userlands;
      declared_flavors = attrNames dependencies.flavors.entries;
      flavor_names = filter userland_presence declared_flavors;
      flavor_record =
        flavor: name:
        let
          role_shell = dependencies.shells."${flavor}.${name}" or null;
          default_shell = dependencies.userlands.${flavor}.shell.login.default_path;
          account_record = record default_shell name (login_value name);
          role_record = account_record // {
            shell = role_shell.login_path;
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
      flavor_address = flavor: { ${ports.flavors.entry} = flavor; };
      flavor_contribution =
        flavor:
        contribution.addressed_contribution hierarchy (flavor_address flavor) {
          accounts = map (flavor_record flavor) names;
          programs = unique (shells ++ flavor_shell_packages flavor);
          steps.transition = map home_step (attrNames node.accounts);
        };
    in
    {
      interface.accounts = attrNames node.accounts;
      contributions = map flavor_contribution flavor_names;
    };
}

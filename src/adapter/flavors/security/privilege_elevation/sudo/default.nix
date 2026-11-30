{
  core,
  ports,
  packages,
  ...
}:
let
  inherit (builtins) concatMap concatStringsSep;
  inherit (packages) sudo writeText;
  inherit (core.module_system) adapter contribution;
  elevation_groups = {
    confirmation = "wheel";
    conjunction = "sudo_conjunction";
    passage = "sudo_passage";
  };
  conjunction_service = "sudo-conjunction";
  elevation_mechanism = core.permission.mechanism {
    name = "sudo";
    requirements = [ "authentication" ];
  };
  inherit (elevation_groups) confirmation conjunction passage;
  elevated_principals = "root,%${confirmation},%${conjunction},%${passage}";
  defaults_lines = [
    "Defaults lecture = never"
    "Defaults:%${conjunction} pam_service=${conjunction_service}"
    "Defaults:${elevated_principals} env_keep+=TERMINFO_DIRS"
    "Defaults:${elevated_principals} env_keep+=TERMINFO"
  ];
  default_rules = [
    {
      accounts = [ "root" ];
      groups = [ ];
      commands = [ "ALL" ];
      options = [ "SETENV" ];
    }
    {
      accounts = [ ];
      groups = [ confirmation ];
      commands = [ "ALL" ];
      options = [ "SETENV" ];
    }
    {
      accounts = [ ];
      groups = [ conjunction ];
      commands = [ "ALL" ];
      options = [ "SETENV" ];
    }
    {
      accounts = [ ];
      groups = [ passage ];
      commands = [ "ALL" ];
      options = [
        "NOPASSWD"
        "SETENV"
      ];
    }
  ];
  tags =
    sudo_rule:
    if sudo_rule.options == [ ] then
      ""
    else
      "${concatStringsSep ":" sudo_rule.options}: ";
  command_list =
    sudo_rule:
    let
      tagged_command = command: "${tags sudo_rule}${command}";
    in
    concatStringsSep ", " (map tagged_command sudo_rule.commands);
  rule_lines =
    sudo_rule:
    let
      commands = command_list sudo_rule;
      account_line = account: "${account}     ALL=(ALL:ALL)    ${commands}";
      group_line = group: "%${group}  ALL=(ALL:ALL)    ${commands}";
    in
    map account_line sudo_rule.accounts ++ map group_line sudo_rule.groups;
in
adapter {
  port = ports.flavors.security.privilege_elevation;
  name = "sudo";
  receivers = [
    ports.flavors.security.authentication.stack
    ports.flavors.base.hierarchy
  ];
  implementation =
    _:
    let
      sudoers = writeText "sudoers" ''
        ${concatStringsSep "\n" (concatMap rule_lines default_rules)}

        ${concatStringsSep "\n" defaults_lines}
      '';
    in
    {
      interface = {
        mechanism = elevation_mechanism;
        groups = elevation_groups;
      };
      contributions = [
        (contribution ports.flavors.security.authentication.stack {
          services = [
            {
              name = "sudo";
              session = null;
            }
            {
              name = conjunction_service;
              session = null;
              factor_combination = "conjunction";
            }
          ];
        })
        (contribution ports.flavors.base.hierarchy {
          groups = [
            confirmation
            conjunction
            passage
          ];
          privileged_programs = [
            {
              path = "/usr/bin/sudo";
              source = "${sudo}/bin/sudo";
            }
            {
              path = "/usr/bin/sudoedit";
              source = "${sudo}/bin/sudoedit";
            }
          ];
          configuration_files = [
            {
              path = "/etc/sudoers";
              source = "${sudoers}";
              mode = "0440";
            }
          ];
        })
      ];
    };
}
